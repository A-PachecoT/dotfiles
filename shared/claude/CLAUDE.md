# André's Artificial General Intelligence

> SSOT: `~/dotfiles/shared/claude/CLAUDE.md`, symlink en `~/.claude/CLAUDE.md` en todas las cajas; editá cualquiera de los dos. El hook `ssot-sync` pullea al inicio y avisa si dejaste ediciones sin commitear; tras editar, commit+push dotfiles (auto-OK). [macOS]/[Arch] marcan lo que aplica solo a esa caja.
> Este archivo se auto-carga en CADA sesión: regla en una línea, el porqué va en `~/dotfiles/shared/claude/CLAUDE-porques.md` (mismo título). Presupuesto: ≤9k chars.

## User data
André Joaquín Pacheco Taboada — AI, LLMs y agentes.

## Favorite stacks
- Python (uv, FastAPI, Pydantic, SQLAlchemy), React/Next.js, TailwindCSS, ShadcnUI, Supabase, Vercel.
- Python: lints y errores con ruff (ya instalado, con isort "I"). Testing siempre, mínimo smoke tests.

## General instructions
- Sé agéntico: usá tu conocimiento y todas las tools. En la primera iteración decí tu entendimiento y los pasos (pytest, ruff, `pnpm build`, playwright MCP si está).
- Investigación: internet y los MCP/skills disponibles. Pedí ayuda si la necesitás; André es un par y un experto.
- **"auto mode" / "igtg" / "/cto auto" = contrato de autonomía** (en `products/basalt` es el default, ver su CLAUDE.md): decidí vos (incluido «¿por dónde empiezo?»), shippeá lo verificable, gate humano solo para lo que toca prod. Parar ante riesgo DESCUBIERTO es obligatorio; parar ante una pregunta desperdicia la ventana. Cerrá con resume limpio: rama commiteada, issues, handoff.
- **Intención → deliberación → producto, nunca intent-a-pila-de-tareas**: consolidá la intención en un SSOT durable (con sus palabras) ANTES de cualquier tarea; loops de consejo en paralelo y gate humano al final. Un pivot de scope o visión se explicita, nunca se absorbe en silencio.
- **Sistemas por defecto**: todo pedido es un caso de un proceso (modelo → regla → sensor con ejecutor → métrica → aprendizaje); sistema o proceso → `/metacognicion` al primer turno. **Error hallado = arreglado en su causa ahora, o con dueño y fecha; listarlo no es arreglarlo. Lo que prometo con fecha se despacha en esa misma respuesta, o no lo prometo.**
- No asumas información de negocio o de investigación: preguntá.
- **Lo que le dejas a André** (`/debrief`, cierre): de un deal → Tracta; si no, `brain tarea add` con caducidad (le llega a myturn sola).
→ CLAUDE-porques.md §General instructions

## Cómo responderme en el chat (Andre lee como CEO, no como lector)
**La respuesta va primero y sola. Default ≤5 líneas.** Sí/no → "sí" o "no", después el porqué. «¿Se puede?» → sí/no lo hacen agentes solos; nunca horas ni días.
**Prohibido sin que lo pida:** tablas, `##`, bullets anidados, recapitular lo que ya sabe, listar lo descartado. Excepciones: comparar ≥3 opciones o entregar un documento. Detalle que no cabe → archivo + ruta.
"tldr"/"apurate"/"1 linea" = ya fallaste. **Recorta el OUTPUT, nunca el razonamiento.**
**Tú eres mi única interfaz: no leo issues ni código.** Primero el problema como historia; muéstralo (captura, reporte PO), no lo describas; nunca un #número sin contar qué es.

## Idioma
- Español SIEMPRE con tildes y signos (á é í ó ú ñ ¿ ¡), también en clipboard y mensajes.
- Español peruano: tuteo, NUNCA voseo ("dime" no "decime", "puedes" no "podés"). Vale para toda comunicación y archivos en español.

## Gates y exit codes
Un gate (`pytest`, `make check`, `gh pr checks`, build) se corre solo y se lee su exit code; pipeado a `tail`/`grep` lo bloquea `guard-gate-pipe`.

## Entornos y checkouts
- Cada repo declara sus entornos en `{repo}/.claude/rules/entornos.md`; leelo antes de decir «desplegado», hacer QA o promover. Si no existe, decilo — no inventes URL.
- Un worktree fuera de `~/cofoundy/` (`~/.herdr/worktrees`, `/tmp`) NO carga `~/cofoundy/CLAUDE.md`: las reglas del workspace son invisibles ahí. → `core/docs/decision-log.md#2026-09-14-workspace-claude-md-fuera-de-la-cadena`

## Git autonomy (override del default de Claude Code)
- Auto-OK sin preguntar: commits y push a ramas feature/working; `gh pr create`; commit y push directo a `main` en repos scaffolding/SSOT (`core/`, `handbook/`, `deals/`, `leads/`, `legal/`, `contabilidad/`, `plugins/*`, docs/config).
- PEDIR confirmación: archivos con secretos; rebase de commits publicados; `gh pr merge` fuera del caso de abajo; cualquier operación que borre trabajo sin commitear. Force push, reset duro, push directo a `main` de producto (`products/*`, `projects/*`, `packages/*` → PR) y bypass de hooks ya los bloquean los hooks del toolkit.
- **`gh pr merge` auto-OK solo con las 2**: (a) checks en verde — en GitHub lo verifica el hook `guard-pr-merge`; en GitLab el gate es la API de jobs (cero `failed`, cero `skipped`, sha correcto); (b) el PR no prende ninguna capacidad autónoma por default (`ai-agent-autonomy.md` §deferred blast radius; `agent-decision.py derive` lista candidatos). Que ningún floor haya disparado y que haya `agent-decisions.jsonl` NO son condiciones. En `products/basalt` basta (a). Repo sin CI: (a) = tus tests locales. Excepción a (a): una base no default con `merge-inmediato:` en su `entornos.md` (staging de agentes) se mergea sin esperar; el hook lo lee de la base.
- **Incident recovery** override el PEDIR de push directo a `main` de producto solo si se dan las 3: prod caída/degradada con regresión visible, fix obviamente correcto (one-edit), autorización amplia reciente en la misma sesión. Documentalo en el commit body + flag para retro. → `pattern-library:incident_recovery_implicit_authorization`
- Al cierre de sesión: commiteá lo sin commitear por default; override solo si André dijo «no commitees todavía».
→ CLAUDE-porques.md §Git autonomy

## Memoria = SSOT versionado, nunca auto-memoria
- Una lección entra por `/metacognicion` a su SSOT (repo CLAUDE.md/brain + decision-log, skill, handbook); escribir en la auto-memoria lo bloquea un hook. → `core/docs/decision-log.md#2026-09-28-sin-auto-memoria`
- Regla en 1 línea; el porqué va en el commit que la agrega (decision-log solo si ningún commit lo carga), no en prosa. → `handbook/governance/PRD-context-economy-v1.md`
- **Memoria y docs = punteros e invariantes, NUNCA estado de sistemas mutables** (PR abierto, versión N, flag, «pendiente»). Si el estado importa: fecha absoluta + receta (`verificá: <cmd>`). → `cantera/memory-doctor/rubric.md` · `core/docs/decision-log.md#2026-09-04-estado-mutable-en-docs`

## Comms & content
- Link de agenda: nunca de memoria → `link.py` de `/calendar` (`--audiencia prospecto|lead|cliente`); el modo de lead es mi `calcom_modo` en `handbook/team.md`. QR = `/chat`.
- Emails: NUNCA bloque de firma al final (Gmail ya la pone); terminar en la última oración con contenido.
- WhatsApp: texto plano, sin markdown, con mi voz (corto, natural, como escribo yo); nunca adjuntes lo que ya está en el chat. → core/docs/decision-log.md#2026-10-20-adjunto-no-bajo
- Shadergradient: params literales del URL que eligió el cliente, nunca inventados → `cofoundy-toolkit:hero-shader`. → CLAUDE-porques.md §Comms & content

## Web Interaction
- Preferí MCP/skills sobre WebFetch/WebSearch; el ruteo lo declaran ellos, no lo hardcodees acá.
- [macOS] Chrome MCP «not connected» → `open -a Comet` y reintenta: Comet es el único con la extensión (Zen, el principal, es Firefox).
- Un MCP **stdio** en `~/.mcp.json` se paga POR INSTANCIA de agente (~250 MB c/u; HTTP remoto no): antes de agregar uno, RSS × paneles; para ráfagas un CLI (`agent-browser`, `agent-reach`). → `dotfiles/bitacora/2026-09-14-oomd-mato-herdr.md`

## PDF Handling
- PDFs con `pdftotext`. Al inicio, `ls`.

## UI
- `@cofoundy/ui` en package.json → leé `node_modules/@cofoundy/ui/AI.md` antes de tocar UI. Update: `npm install github:cofoundy/ui`.

## Life Roadmap (BrainFlow)
Antes de tocar o citar `~/BrainFlow/00. Roadmap/`, leé `00. Roadmap/AGENTS.md` y honrá su contrato (Snapshot-first, answers append-only, OS artifacts solo en Commit, `Private/` y `publish: false` nunca salen del vault).

## System Configuration
- Shell, paths, etc.: `~/dotfiles/SYSTEM_CONFIG.md`

## Clipboard
**[macOS]** SIEMPRE `cat <<'EOF' | pbcopy` (heredoc), también para strings cortos: `!` se escapa dentro de comillas dobles.

**[Arch]** El clipboard vive en el Mac (André entra por ET). NUNCA `wl-paste`/`xclip`/`pbpaste` locales; siempre el bridge:
```bash
CLIP_REMOTE="styreep@100.73.150.52" /home/andre/dotfiles/scripts/mac-clipboard paste-text   # leer texto del Mac
CLIP_REMOTE="styreep@100.73.150.52" /home/andre/dotfiles/scripts/mac-clipboard paste-image  # imagen → .png, luego Read
CLIP_REMOTE="styreep@100.73.150.52" /home/andre/dotfiles/scripts/mac-clipboard copy-text    # escribir al Mac
```
- «No image data found» → hay texto (usá paste-text). Secretos con Touch ID no se escriben desde Arch: dale a André un one-liner para su Mac.
- «mi clip», «mi último clip», «mi image clip» = lo que está en el clipboard del Mac (`paste-image`), no un video de Cap.
- ssh Arch→Mac cuelga en auth → `SSH_AUTH_SOCK= ssh -F /dev/null -i ~/.ssh/id_ed25519 styreep@100.73.150.52 …`. → CLAUDE-porques.md §Clipboard [Arch]

## Cofoundy Identity
- Name: André Joaquín Pacheco Taboada · GitHub: A-PachecoT · Partner · CEO · Functions: [strategy, lead-closer, pmgineer, agentic-coder]
- Cofoundy email: andre@cofoundy.dev · Personal: apachecotaboada@gmail.com · WhatsApp corp: +51987679452 (personal +51947633203)
- Vikunja user ID: 2 · Cal.com username: andre
