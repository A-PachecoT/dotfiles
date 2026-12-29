#!/usr/bin/env bash
# runner-hygiene.sh — higiene de disco de los runners de GitHub Actions (cofoundy-hq).
#
# Por qué (2026-10-22): el disco de hq llegó al 100 % otra vez, ahora sin culpa de Docker:
# 15 GB en los `_work` de 13 runners (checkouts, node_modules, _temp que nadie borra), 2,3 GB de
# `_diag` (6.500 logs por runner, desde septiembre) y 5,5 GB de cachés npm/pnpm/playwright de
# `gh-runner`. `deploy.sh` de staging abortaba por falta de espacio y el CI de todos los repos
# se frenaba. Además `hq-inbox-ai-light-3` llevaba 4 días caído por un OOM y nadie lo levantó.
#
# Qué hace, en orden:
#   1. `_work` de cada runner OCIOSO: lo vacía si pesa > WORK_MAX_MB o si el disco está ≥ UMBRAL_PCT.
#      El runner se para antes y se levanta después, para que no tome un job a mitad del borrado.
#      Un runner con `Runner.Worker` vivo (job en curso) no se toca.
#   2. `_diag`: borra logs de más de DIAG_DIAS días.
#   3. Cachés de `gh-runner` (npm, pnpm, uv, playwright) si el disco está ≥ UMBRAL_PCT y no hay
#      ningún job corriendo: todo se vuelve a bajar en el próximo job.
#   4. Runners habilitados en estado `failed` (OOM, disco lleno): reset-failed + start.
#   6. bin/externals de todos los runners con hardlinks: una copia por archivo, no una por runner.
# 2026-11-11 (tercer disco lleno): el chequeo de «job en curso» buscaba `bin/Runner.Worker` y el
# binario vive en `bin.<versión>/`, así que nunca veía un job; cada 6 h no alcanzaba (79 % → 100 % en
# 5 h). Ahora: patrón arreglado, timer cada 30 min y checkouts rancios fuera (paso 0).
#   5. `tmp_pack_*` de más de 2 h en los repos de ~/cofoundy: un `git fetch` cortado deja su descarga a medias y
#      git no la borra hasta un `gc` (2026-12-10: 3,3 GB en deals y leads, disco al 99 %, el motor de agentes cayó).
# Log → journald (`journalctl -u runner-hygiene`). Exit 0 salvo error inesperado.
set -euo pipefail
RAIZ="${RAIZ:-/opt/actions-runner}"
UMBRAL_PCT="${UMBRAL_PCT:-80}"
WORK_MAX_MB="${WORK_MAX_MB:-1000}"
DIAG_DIAS="${DIAG_DIAS:-7}"
USUARIO="${USUARIO:-gh-runner}"
STALE_HORAS="${STALE_HORAS:-24}"

uso() { df --output=pcent / | tail -1 | tr -dc '0-9'; }
servicio() { systemctl list-units --all --plain --no-legend "actions.runner.*.$1.service" | awk '{print $1}' | head -1; }
antes=$(uso)

# 5. Va primero: no para nada. Sin `git` vivo o no, 2 h sobran para cualquier fetch en curso.
find "${WORKSPACE:-/home/andre/cofoundy}" -path '*/.git/objects/pack/tmp_pack_*' -type f -mmin +120 \
  -printf 'descarga de git a medias: %p (%s bytes)\n' -delete 2>/dev/null || true

# 0. Checkouts de repos que el runner ya no usa (un repo renombrado deja el viejo para siempre:
#    2026-11-11, fovente → tracta duplicó el checkout en 6 runners y llenó el disco). Se borra
#    todo `_work/<repo>` sin tocar en STALE_HORAS, sin importar el umbral; los `_*` del runner no.
for d in "$RAIZ"/*/_work/*/; do
  case "$(basename "$d")" in _*) continue ;; esac
  [ -n "$(find "$d" -maxdepth 0 -mmin -$((STALE_HORAS * 60)))" ] && continue
  [ -n "$(find "$d" -maxdepth 2 -newermt "-${STALE_HORAS} hours" -print -quit)" ] && continue
  echo "$(basename "$(dirname "$(dirname "$d")")"): checkout rancio $(basename "$d") ($(du -sm "$d" | cut -f1) MB, > ${STALE_HORAS} h sin uso)"
  rm -rf "$d"
done

for dir in "$RAIZ"/*/; do
  nombre=$(basename "$dir")
  [ -d "$dir/_work" ] || continue
  [ -n "$(ls -A "$dir/_work")" ] || continue
  if pgrep -f "$RAIZ/$nombre/bin[^/]*/Runner.Worker" >/dev/null; then
    echo "$nombre: job en curso, no se toca"
    continue
  fi
  mb=$(du -sm "$dir/_work" | cut -f1)
  [ "$mb" -gt "$WORK_MAX_MB" ] || [ "$(uso)" -ge "$UMBRAL_PCT" ] || continue
  svc=$(servicio "$nombre")
  activo=no
  if [ -n "$svc" ] && systemctl is-active -q "$svc"; then
    activo=si
    systemctl stop "$svc"
  fi
  # Con el listener abajo no entra un job nuevo mientras se borra.
  find "$dir/_work" -mindepth 1 -maxdepth 1 -exec rm -rf {} +
  [ "$activo" = si ] && systemctl start "$svc"
  echo "$nombre: _work vaciado (${mb} MB)"
done

find "$RAIZ"/*/_diag -type f -mtime +"$DIAG_DIAS" -delete 2>/dev/null || true

# Versiones viejas del runner: la autoactualización deja `bin.<vieja>/` y `externals.<vieja>/`
# (~680 MB por runner) y solo re-apunta los symlinks `bin` y `externals`. 2026-12-03: 7,4 GB de
# 2.338.0 en 13 runners con el disco al 88 %. Se borra todo `bin.*`/`externals.*` al que no apunte
# su symlink; un runner sin symlinks (deshabilitado, layout viejo) no se toca.
for dir in "$RAIZ"/*/; do
  dir=${dir%/}
  [ -L "$dir/bin" ] && [ -L "$dir/externals" ] || continue
  bin_vivo=$(readlink -f "$dir/bin"); ext_vivo=$(readlink -f "$dir/externals")
  for v in "$dir"/bin.* "$dir"/externals.*; do
    [ -d "$v" ] || continue
    [ "$v" = "$bin_vivo" ] || [ "$v" = "$ext_vivo" ] && continue
    pgrep -f "$v/" >/dev/null && continue
    echo "$(basename "$dir"): versión vieja $(basename "$v") ($(du -sm "$v" | cut -f1) MB)"
    rm -rf "$v"
  done
done

# Una sola copia de bin/externals para todos los runners (2026-12-23): son idénticos entre runners
# (~650 MB c/u × 15 = 10 GB) y con el CI vivo el disco volvió al 100 %. `hardlink` deja un solo archivo
# por contenido; no borra nada y la autoactualización del runner escribe carpetas nuevas, no las edita.
if command -v hardlink >/dev/null; then
  ahorro=$(hardlink -c "$RAIZ"/*/externals.* "$RAIZ"/*/bin.* 2>/dev/null | awk -F: '/Saved/{gsub(/^ +/,"",$2);print $2}')
  echo "bin/externals deduplicados: ${ahorro:-0}"
fi

# Las cachés las comparten todos los runners: sólo se borran sin ningún job en curso.
if [ "$(uso)" -ge "$UMBRAL_PCT" ] && id "$USUARIO" >/dev/null 2>&1 && ! pgrep -f "$RAIZ/.*/bin[^/]*/Runner.Worker" >/dev/null; then
  casa=$(getent passwd "$USUARIO" | cut -d: -f6)
  echo "AVISO: disco en $(uso)% (≥ ${UMBRAL_PCT}%); borro cachés de $USUARIO" >&2
  rm -rf "$casa/.npm/_cacache" "$casa/.cache/pnpm-store" "$casa/.cache/ms-playwright" "$casa/.cache/uv" "$casa/.cache/pip"
fi

# 7. /tmp en RAM (2026-12-28): desde el arranque del 23-dic /tmp es tmpfs (default de Ubuntu 26.04),
#    así que lo que el CI deja ahí ocupa RAM y swap, no disco. Los basetemp de pytest
#    (`pytest-of-gh-runner/pytest-N`, ~380 MB por corrida de Backend Tests) no se purgaban: 3,9 GB,
#    /tmp al 92 %, swap al 90 % y systemd-oomd mató 4 veces en el día al runner que corría Backend Tests.
#    Se borra lo de $USUARIO en /tmp sin ningún archivo tocado en TMP_MIN minutos (un job vivo escribe
#    sin parar y Backend Tests corta a los 30 min), y nunca el destino de `pytest-current`.
TMP_MIN="${TMP_MIN:-120}"
if [ "$(findmnt -no FSTYPE /tmp 2>/dev/null)" = tmpfs ] && id "$USUARIO" >/dev/null 2>&1; then
  tmp_antes=$(df --output=used -m /tmp | tail -1 | tr -dc '0-9')
  base="/tmp/pytest-of-$USUARIO"
  vivo=$(readlink -f "$base/pytest-current" 2>/dev/null || true)
  borrar() {
    [ "$1" = "$vivo" ] && return 0
    [ -n "$(find "$1" -mmin -"$TMP_MIN" -print -quit 2>/dev/null)" ] && return 0
    rm -rf "$1"
  }
  for d in "$base"/pytest-[0-9]*; do [ -d "$d" ] && borrar "$d"; done
  while IFS= read -r -d '' e; do
    [ "$e" = "$base" ] || borrar "$e"
  done < <(find /tmp -mindepth 1 -maxdepth 1 -user "$USUARIO" -print0)
  echo "/tmp (tmpfs) de $USUARIO: ${tmp_antes} MB → $(df --output=used -m /tmp | tail -1 | tr -dc '0-9') MB usados"
fi

for svc in $(systemctl list-units --all --plain --no-legend --state=failed 'actions.runner.*' | awk '{print $1}'); do
  systemctl is-enabled -q "$svc" || continue
  systemctl reset-failed "$svc"
  systemctl start "$svc" && echo "$svc: estaba caído, levantado"
done

echo "disco ${antes}% → $(uso)%"
