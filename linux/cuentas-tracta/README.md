# cuentas-tracta

Timer de systemd que corre el tablero de cuentas de Tracta (`cuenta.py estado`, skill `cuenta-tracta` de cofoundy-pms)
de lunes a sábado a las 07:40. Si alguna cuenta está atrasada, le manda el tablero a `pm-cuentas-tracta` por el bus con
timbre, que lo despierta. El script vive en el plugin: `skills/cuenta-tracta/scripts/estado-diario.sh`.

Instalado en la Arch el 2026-12-21 con el sí de André. Verifica: `systemctl --user list-timers cuentas-tracta-estado.timer`.
Instalar: `cd ~/dotfiles/linux && stow -t ~ --ignore=README.md cuentas-tracta && systemctl --user daemon-reload && systemctl --user enable --now cuentas-tracta-estado.timer`.
Probar: `systemctl --user start cuentas-tracta-estado.service` y leer `~/.local/state/cofoundy/cuentas-tracta-estado.txt`.
