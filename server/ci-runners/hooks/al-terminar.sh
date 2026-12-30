#!/bin/bash
# Hook job-completed de los runners de hq (ACTIONS_RUNNER_HOOK_JOB_COMPLETED).
# 1. Borra la copia del repo que dejó el job: sin esto _work crecía ~4 GB/h y llenaba el disco
#    (staging de Tracta no podía desplegar, 2026-12-16). Sólo dentro de /opt/actions-runner/<runner>/_work/.
# 2. Recorta la caché de build de Docker a 1 GB al terminar (30-dic): cada Docker Build de tracta
#    deja 3,5-4,6 GB que `docker-hygiene` recién podaba hasta 10 min después, y en ese hueco
#    arrancaban los siguientes jobs. Lo que usa un build en curso no se borra (prune sólo toca lo libre).
ws="${GITHUB_WORKSPACE:-}"
case "$ws" in
  /opt/actions-runner/*/_work/?*) find "$ws" -mindepth 1 -maxdepth 1 -exec rm -rf {} + 2>/dev/null || true ;;
esac
tmp="${RUNNER_TEMP:-}"
case "$tmp" in
  /opt/actions-runner/*/_work/_temp) find "$tmp" -mindepth 1 -maxdepth 1 -exec rm -rf {} + 2>/dev/null || true ;;
esac
if command -v docker >/dev/null; then
  r=$(timeout 90 docker builder prune -f --all --max-used-space "${BUILD_MAX:-1GB}" 2>/dev/null | tail -1)
  case "$r" in *"0B"|"") ;; *) echo "caché de build de Docker recortada: $r" ;; esac
fi
exit 0
