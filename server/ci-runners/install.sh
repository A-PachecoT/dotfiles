#!/usr/bin/env bash
# Topes de memoria de los runners de tracta y hooks de job de todos los runners de hq (idempotente). Uso: sudo ./install.sh
# Cambiar de slice exige reiniciar el runner: sólo se reinicia uno OCIOSO (sin Runner.Worker);
# uno con un job vivo queda pendiente y se avisa — volver a correr esto cuando termine.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
pre=actions.runner.cofoundy-inbox-ai.hq-inbox-ai
install -m 0644 "$here/ci-pesado.slice" /etc/systemd/system/ci-pesado.slice
for n in 1 2; do
  install -D -m 0644 "$here/pesado.conf" "/etc/systemd/system/$pre-$n.service.d/pesado.conf"
done
for n in 1 2 3 4; do
  install -D -m 0644 "$here/liviano.conf" "/etc/systemd/system/$pre-light-$n.service.d/limits.conf"
done
systemctl daemon-reload
pendiente=0

# Hooks de job de TODOS los runners de hq (no sólo tracta): guarda de disco al empezar y limpieza
# (+ recorte de la caché de build) al terminar. Ver hooks/*.sh. El runner lee su .env al arrancar:
# un runner cuyo .env cambió se reinicia sólo si está ocioso.
deps=/opt/actions-runner/_deps
install -m 0755 "$here/hooks/al-empezar.sh" "$deps/al-empezar.sh"
install -m 0755 "$here/hooks/al-terminar.sh" "$deps/limpiar-al-terminar.sh"
fijar() { # fijar <archivo .env> <VAR> <valor>
  grep -qx "$2=$3" "$1" && return 0 # sin cambio no se reescribe: la mtime dice si hay que reiniciar
  if grep -q "^$2=" "$1"; then sed -i "s|^$2=.*|$2=$3|" "$1"; else echo "$2=$3" >>"$1"; fi
}
for dir in /opt/actions-runner/*/; do
  dir=${dir%/}; nombre=$(basename "$dir"); envf="$dir/.env"
  [ -f "$dir/.runner" ] && [ -f "$envf" ] || continue
  antes=$(sha256sum "$envf")
  fijar "$envf" ACTIONS_RUNNER_HOOK_JOB_STARTED "$deps/al-empezar.sh"
  fijar "$envf" ACTIONS_RUNNER_HOOK_JOB_COMPLETED "$deps/limpiar-al-terminar.sh"
  case "$nombre" in # pesados: un Frontend E2E deja ~4 GB en _work; timeouts de 20-75 min
    hq-inbox-ai-1|hq-inbox-ai-2) fijar "$envf" DISCO_MIN_MB 5000; fijar "$envf" DISCO_ESPERA_MAX_S 480 ;;
  esac
  u=$(systemctl list-units --all --plain --no-legend "actions.runner.*.$nombre.service" | awk '{print $1}' | head -1)
  # Al día = .env sin cambios Y el runner arrancó después de su última edición (re-correr esto
  # levanta los que quedaron pendientes por tener un job vivo la vez anterior).
  inicio=$(date -d "$(systemctl show -p ActiveEnterTimestamp --value "$u" 2>/dev/null)" +%s 2>/dev/null || echo 0)
  [ "$antes" = "$(sha256sum "$envf")" ] && [ "$(stat -c %Y "$envf")" -le "$inicio" ] && continue
  [ -n "$u" ] && systemctl is-enabled -q "$u" 2>/dev/null || { echo "$nombre: .env actualizado (runner deshabilitado)"; continue; }
  if pgrep -f "$dir/bin[^/]*/Runner.Worker" >/dev/null; then
    echo "$nombre: .env actualizado, job en curso: NO se reinicia (pendiente)"; pendiente=1; continue
  fi
  systemctl restart "$u"; echo "$nombre: .env actualizado, reiniciado"
done
for n in 1 2; do
  u="$pre-$n.service"
  slice=$(systemctl show -p ControlGroup --value "$u")
  case "$slice" in */ci-pesado.slice/*) echo "$u: ya en ci-pesado.slice"; continue ;; esac
  if [ "$(systemctl is-active "$u")" = active ] && pgrep -f "/opt/actions-runner/hq-inbox-ai-$n/bin[^/]*/Runner.Worker" >/dev/null; then
    echo "$u: job en curso, NO se reinicia (pendiente)"; pendiente=1; continue
  fi
  systemctl restart "$u"; echo "$u: reiniciado en ci-pesado.slice"
done
systemctl show ci-pesado.slice -p MemoryHigh -p MemoryMax -p MemorySwapMax --no-pager
exit $pendiente
