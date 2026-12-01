# 2026-11-26 — Arch ahogado otra vez: presupuesto de caja para tests (slice + turnos + barredor)

## Contexto
14:07: load 291 en 16 cores, swap 19/19G, 33 sesiones. Tres sitios `/cto` de tracta (compositor-ia, formularios-meta, senales-meta)
corrían a la vez 3 vitest (~8G entre los tres) y pytest-xdist (~15 workers), con 17 claude encima. André: «pasa casi todos los días».

## Por qué el guard del 14-nov no alcanzó
- Capeaba CADA corrida (8G), no cuántas juntas: 3 × 8G no caben en 31G.
- Dos pytest corrían fuera de su scope, en `hc-hold-*.service` (el holder de paneles de la Herdr app, 10G RAM + 10G swap sin techo).

## Qué se hizo
- Matar los 3 vitest → disponible 4G → 11G, load 291 → 114.
- `linux/agent-heavy` (stow): `agent-heavy.slice` (MemoryHigh 12G, MemoryMax 14G, MemorySwapMax 2G, CPU/IO weight 20);
  `agent-heavy run` = turnos con flock (máx. 2, `AGENT_HEAVY_SLOTS`) + scope 8G/RuntimeMaxSec 1h en el slice;
  `agent-heavy sweep` cada 10 s (timer) mueve al slice, vía `StartTransientUnit` con `PIDs`, todo árbol pytest/vitest/jest/next build/tsc/mypy
  del user manager que esté fuera. `next dev`/`next-server` NO entra (es servidor, no corrida).
- `claude-guard-test-load.py` reescribe a `agent-heavy run` si existe; si no, el scope de antes con `--slice=agent-heavy.slice`.

## Validación
- 35 tests (guard + agent-heavy) en Mac; ruff limpio.
- Arch: el primer sweep movió 4 árboles; el timer atrapó un pytest nuevo en el primer tick. Load 25 a los 7 min.
- 3 `agent-heavy run` simultáneos: dos a 6 s, el tercero esperó turno (12 s), los tres en el slice, exit code 3 propagado.
- Hook real en Arch: `npx vitest run` → `agent-heavy run -- /usr/bin/zsh -c '…'`.

## Learnings
- Un tope por corrida sin tope de concurrencia no es un presupuesto: falta la suma.
- systemd trata el guion de un slice como jerarquía: `agent-heavy.slice` vive en `agent.slice/agent-heavy.slice`. Inocuo aquí.
- Un barredor que mueve procesos al cgroup cubre lo que un hook no ve (background, `hc run`, subagentes).

## Opción E, acotada (2026-11-28)
- Medido: cada claude ocioso tiene 40-100 MB en swap (~1.2G los 16). Lo gordo eran dev servers olvidados:
  `next dev` de inbox-ai/tarjeta-cotizacion (12 días, 3.6G swap) y de el-deily/reportes-po (10 días, 0.9G), sin conexiones.
- Cerrar claudes por edad se descartó: puede dejar un turno, `/loop` o `/goal` a medias, y el brain solo ve huérfanas
  las tareas enlazadas en Vikunja. **Regla: ningún timer mata un `claude`**; cerrar sesiones lo decide André.
- `agent-heavy reap-dev` (timer 15 min): apaga next dev / vite / astro dev de paneles y scopes (nunca un `.service`
  puesto a propósito) con 24 h sin conexiones ENTRANTES a sus puertos; la primera vista cuenta como vida, así que
  desplegar nunca apaga nada. Log con cwd en `~/.local/state/agent-heavy/reaped.log`.
- Validación: 48 tests; en Arch, un dev server falso sobrevivió con una conexión abierta y se apagó 4 s después de cerrarla.
- 2 días de sweep: 322 corridas movidas al slice, 0 fallas; load 11, 16G disponibles, swap 15G (de 19G).
- Quedó para después (punto 3): un sensor matinal en myturn con las sesiones quietas por más de 3 días y su resume.

## 2026-12-01 — el sweep no tomaba turno
- 14:07: load 332, swap 19/19G. El sweep SÍ había metido al slice 3 `uv run pytest -n 4` de tracta (rafaga-media,
  promesa-humano, needs-reply), pero los turnos solo existían en `run`: lo barrido corría todo a la vez.
- Matar no sirve solo: los 3 agentes relanzaron sus pytest en 15 s.
- Fix: tras barrer, `gate()` congela (`cgroup.freeze`) las corridas `sweep` de más sobre AGENT_HEAVY_SLOTS, la más
  nueva primero, y descongela de a una la más vieja cuando hay turno y ≥4G disponibles (AGENT_HEAVY_MIN_AVAIL_G).
  Las de `run` nunca se congelan (ya tienen turno por flock). Congelar en vez de matar: el agente solo espera.
- Validación: 36 tests; en Arch el primer sweep descongeló 1 y dejó 1 congelada con 2 activas; load 332 → 93 en 5 min.
- Pendiente aparte: el panel holder `hc-hold-*` carga 12.6G + 5.3G swap (27 claudes); gnome-keyring tiene 1.3G en swap.
