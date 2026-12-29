#!/usr/bin/env bash
# Topes de memoria de los runners de tracta en hq (idempotente). Uso: sudo ./install.sh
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
