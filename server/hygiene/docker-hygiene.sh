#!/usr/bin/env bash
# docker-hygiene.sh — higiene de disco de un host Docker con runners de CI (cofoundy-hq).
#
# Por qué (2026-10-06): los service containers de CI (postgres/redis declaran VOLUME) dejaron
# 888 volúmenes anónimos huérfanos = 26 GB; el disco de hq llegó al 100 % y los runners de
# inbox-ai cayeron en loop con «No space left on device». Fix de raíz: tmpfs en ci.yml
# (inbox-ai#1894). Esto es la red: que ninguna fuga futura vuelva a llenar el disco.
#
# Sólo borra lo que ningún contenedor (corriendo o parado) referencia:
#   - volúmenes anónimos huérfanos (`docker volume prune` sin -a: los con nombre no se tocan)
#   - imágenes colgantes (sin tag) y caché de build de más de 7 días
# Si el disco sigue sobre UMBRAL_PCT, además borra imágenes sin usar de más de 3 días y lo dice.
# Log → journald (`journalctl -u docker-hygiene`). Exit 0 siempre que docker responda.
set -euo pipefail
UMBRAL_PCT="${UMBRAL_PCT:-85}"

uso() { df --output=pcent / | tail -1 | tr -dc '0-9'; }
antes=$(uso)
vol=$(docker volume prune -f | tail -1)
img=$(docker image prune -f | tail -1)
bld=$(docker builder prune -f --filter until=168h | tail -1)
# Tope de la caché de build, sin importar su edad: con CI cada pocos minutos toda la caché es «de
# esta semana» y el filtro de 168 h no borraba nada (2026-12-03: 2 → 6,5 GB en 4 h, disco al 92 %).
# Conserva lo usado más reciente hasta el tope; lo que está en uso nunca se borra.
# --all es lo que cuenta (2026-12-27): sin él, prune solo mira la caché «colgante», y la de los
# builds del CI no lo es; medido: 923 MB «reclaimable» y `builder prune -f` liberó 0 B, mientras
# `buildx prune -af` liberó 3,76 GB (disco de 5,4 a 8,8 GB) con el enjambre mergeando a develop.
bld_tope=$(docker builder prune -f --all --max-used-space "${BUILD_MAX:-1GB}" | tail -1)
bld="${bld} · tope ${BUILD_MAX:-1GB}: ${bld_tope}"
echo "disco ${antes}% → $(uso)% · volúmenes: ${vol} · imágenes: ${img} · build: ${bld}"

# Caché de build retenida (2026-12-17): los builds que mueren por disco lleno dejan su caché marcada
# «en uso» dentro de dockerd; `builder prune` libera 0 B aunque no haya ningún job (13 GB, reclaimable 0)
# y solo se suelta reiniciando dockerd. Con live-restore (daemon.json) los contenedores siguen vivos:
# la oficina y los stagings no se cortan. Solo sin jobs de CI vivos y como mucho una vez cada 6 h.
bytes() { numfmt --from=iec "$(echo "$1" | sed -E 's/([0-9.]+)([kMGT]?)B/\1\2/; s/k/K/')" 2>/dev/null || echo 0; }
cache_total=$(docker system df --format '{{.Type}}|{{.Size}}|{{.Reclaimable}}' | awk -F'|' '$1=="Build Cache"{print $2}')
cache_libre=$(docker system df --format '{{.Type}}|{{.Size}}|{{.Reclaimable}}' | awk -F'|' '$1=="Build Cache"{split($3,a," ");print a[1]}')
marca=/var/lib/docker-hygiene.ultimo-reinicio
if [ "$(uso)" -ge "$UMBRAL_PCT" ] \
   && [ "$(bytes "${cache_total:-0B}")" -gt "$(bytes "${BUILD_MAX:-1GB}")" ] \
   && [ "$(bytes "${cache_libre:-0B}")" -eq 0 ] \
   && ! pgrep -f 'Runner.Worker' >/dev/null \
   && [ "$(docker info --format '{{.LiveRestoreEnabled}}')" = "true" ] \
   && { [ ! -f "$marca" ] || [ $(( $(date +%s) - $(stat -c %Y "$marca") )) -gt 21600 ]; }; then
  echo "AVISO: caché de build retenida (${cache_total}, 0 B liberables, sin jobs); reinicio dockerd con live-restore" >&2
  touch "$marca"
  systemctl restart docker
  sleep 10
  echo "tras reiniciar: $(docker builder prune -af | tail -1) · disco $(uso)%" >&2
fi

if [ "$(uso)" -ge "$UMBRAL_PCT" ]; then
  echo "AVISO: disco en $(uso)% (≥ ${UMBRAL_PCT}%) tras la higiene; borro imágenes sin usar de > 72 h" >&2
  docker image prune -af --filter until=72h | tail -1
  echo "disco tras el modo agresivo: $(uso)%" >&2
fi
