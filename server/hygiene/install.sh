#!/usr/bin/env bash
# Instala la higiene de disco (Docker + runners de CI) en un host Linux con systemd (idempotente). Uso: sudo ./install.sh
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
for n in docker-hygiene runner-hygiene; do
  install -m 0755 "$here/$n.sh" "/usr/local/sbin/$n.sh"
  install -m 0644 "$here/$n.service" "$here/$n.timer" /etc/systemd/system/
done
install -m 0644 "$here/staging-logs.logrotate" /etc/logrotate.d/cofoundy-staging-logs
logrotate --debug /etc/logrotate.d/cofoundy-staging-logs 2>&1 | grep -q 'error' && { echo "logrotate: config inválida" >&2; exit 1; }
# live-restore: reiniciar dockerd no corta los contenedores (docker-hygiene lo usa para soltar caché retenida).
# Se aplica con reload, sin reiniciar nada.
if ! grep -q '"live-restore": *true' /etc/docker/daemon.json 2>/dev/null; then
  [ -s /etc/docker/daemon.json ] && { echo "daemon.json ya existe sin live-restore: agrégalo a mano" >&2; exit 1; }
  echo '{"live-restore": true}' > /etc/docker/daemon.json
  systemctl reload docker
fi
systemctl daemon-reload
systemctl enable --now docker-hygiene.timer runner-hygiene.timer
systemctl list-timers docker-hygiene.timer runner-hygiene.timer --no-pager
