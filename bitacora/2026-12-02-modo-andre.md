# 2026-12-02 — Modo André: las respuestas llegan cortas sin detectar texto

## Contexto
André pidió «tldr» o «resume» 12 veces en una semana (IPH 20–25-nov, Callejón 1-dic, forms 25-nov) con la regla de ≤5 líneas cargada en su CLAUDE.md. Propuestas 3, 15 y 24 de `core/log/evolucion/propuestas/2026-12-02.md`. André vetó chequeos que lean el texto (2-dic) y pidió un modo estilo poteto-mode.

## Por qué no bastaba la línea que ya existía (lo que dicen los transcripts)
- Los largos no eran respuestas a preguntas suyas: eran cierres después de trabajar solo, disparados por otro agente (hc), un despertador o una tarea en segundo plano. La regla decía «la respuesta va primero» y tenía la salida «entregar un documento»; un reporte de cierre se metía por ahí con títulos en negrita.
- La mitad de los «tldr» vinieron después de respuestas de 1 a 6 líneas: «no entendí qué es esa tarea», «pa qué es ese git», «explícame desde cero». Eso es jerga (#331, t1c5, «escucha», «recibo») y falta de orientación para quien vuelve horas después, no largo. Un chequeo de largo no los habría visto.
- El CLAUDE.md llega como mensaje de usuario, 9,6k caracteres entre muchas inyecciones de SessionStart. Un output style va con cada request y no se pierde al compactar.

## Qué cambió
- `shared/claude/output-styles/andre.md` (con `keep-coding-instructions: true`), activado con `"outputStyle": "andre"` en `settings.template.json`; `install.sh claude` lo linkea y lo mergea. La sección «Cómo responderme» salió del CLAUDE.md (queda un puntero de una línea): 9 640 → 8 995 caracteres, con test (`scripts/tests/test_claude_md_budget.py`).
- Se eligió output style y no un hook SessionStart: el hook inyecta texto en el mismo lugar que el CLAUDE.md que ya se ignoraba.
- Ojo: un `outputStyle` en el settings de un proyecto pisa el del usuario. `plugins/cofoundy-toolkit/.claude/settings.local.json` tenía `"Concise"` (no existe, caía a Default); se quitó.

## Prueba (sesiones reales cortadas justo antes de la respuesta y repetidas)
Corte del transcript real en el mismo punto, `claude -p --resume` en el cwd original, solo herramientas de lectura (+ Write). Las corridas leen archivos de hoy, así que el contenido cambia; lo que se compara es la forma. Los cierres sin terminal gastan ~25 palabras explicando eso, cosa que en una sesión real no pasa.

| caso | árbol viejo | modo v3 |
|---|---|---|
| IPH 20-nov 16:07 «cómo vamos para la reu tldr» | 145 palabras | 120 |
| IPH 20-nov 16:16 (mensaje de otro agente) | 144 | 77 |
| Callejón 1-dic 14:14 (cierre) | 240, bloques en negrita | 99, sin bloques |
| forms 25-nov 12:31 (cierre) | 231, bloques en negrita | 172 (3 decisiones suyas en lista) |
| «arma el reporte completo de forms en noviembre» | — | 1 607 palabras, documento completo |

No llega a 60 palabras en todos: forms trae tres decisiones de André y IPH 16:07 un estado con contexto. Garantizarlo exigiría un chequeo del texto, que André vetó.

## Métrica
«tldr»/«resume» por semana en sus sesiones; ya la cuenta el barrido de evolución (`core/log/evolucion`). Línea base: 12 en la semana al 2-dic.

## Salidas

### iph1610 — árbol viejo

> No hay reunión agendada con IPH. La demo con sus casos ya se hizo el 24 de noviembre: Gianfranco le dio OK al precio dicho de voz (S/ 7 500 de puesta en marcha + S/ 2 400 al mes), y quien decide es Karol. Desde entonces Karol no contesta. Le mandaste correo el 25 y el 1-dic, y Máfer ya no está en el proceso.
> 
> El lunes 7 a las 10:00, si Karol sigue sin agendar, toca escribirle por WhatsApp con 10 minutos de llamada y, si no responde, ir directo con Gianfranco. Eso ya está en Tracta.
> 
> Lo de SINTAD en paralelo el primer mes ya estaba anotado como tu decisión desde el 20-nov, así que no hay que cambiar nada.
> 
> Ojo: en esta sesión no tengo terminal ni Tracta, así que esto sale de la bitácora y no lo verifiqué en vivo.

### iph1610 — modo v3

> No hay reunión agendada con IPH todavía. La demo del martes 24 la hiciste solo con Gianfranco, le dijiste el precio de voz y te contestó «OK». Pero quien decide es Karol, y no ha respondido ni al correo del 25 ni al de ayer; Máfer dice que ya no está en el proceso y que esta semana están a full con operaciones.
> 
> Lo de SINTAD en paralelo el primer mes ya está anotado como decisión tuya desde el 20.
> 
> Nada tuyo por ahora. Si el lunes 7 a las 10:00 Karol sigue sin agendar, te preparo un WhatsApp para ella proponiéndole 10 minutos de llamada, y si tampoco responde, le escribimos directo a Gianfranco. El detalle está en `clients/IPH/BITACORA.md`.

### iph1617 — árbol viejo

> Ese reporte es del 20 de noviembre y ya quedó viejo: con esos hallazgos hiciste la demo el 24 de noviembre, pero solo entró Gianfranco. Le dijiste el precio de voz y te contestó «OK». Dijo que decide Karol y te pidió un correo con las diapositivas para pasárselo él.
> 
> Lo que toca ahora es lo que quedó para esta semana: escribirles si Karol no ha agendado. Desde esta sesión no puedo confirmar si el correo salió ni si contestaron: la terminal y el acceso a Gmail están apagados aquí, y no se pudo actualizar el repo de deals (tu copia tiene cambios sin guardar que chocan con lo nuevo).
> 
> Ábreme una sesión con terminal y reviso el hilo con Gianfranco y Karol. Si no contestaron, te dejo el seguimiento listo para aprobar, por otro canal (WhatsApp a Karol) y no un correo más.

### iph1617 — modo v3

> Ese reporte es del 20-nov y te llegó tarde. Ya lo usaste: el 24-nov le mostraste a Gianfranco la diferencia de 106 contra 108 cajas de Cava y el «Cert. 63», que en realidad era del seguro. Él quedó en revisar lo de las cajas. No tienes nada que hacer con este reporte.
> 
> Ojo: la reunión del 24-nov tiene su registro en `clients/IPH/transcripts/2026-11-24_demo-revision.md`, pero en la BITACORA no hay nada después del 17-nov. ¿Quieres que la complete?

### callejon — árbol viejo

> El reparto automático de chats nuevos de ten_cofoundy ya funciona. Mi cierre quedó a medias porque en esta sesión no tengo Bash, así que no puedo commitear ni avisar al copiloto por bus.
> 
> **Prueba con el despertador de la Mac (1-dic, 14:12):** usé dos chats de prueba con la IA apagada, así que no salió nada a nadie.
> - El número de la Pollada fue a 🎨 portafolios (t1c3) y el número nuevo a 🤝 comercial (t1c5). Cada chat quedó con un solo dueño.
> - Comercial despertó al momento. Portafolios recibió el toque, pero el aviso quedó en cola porque t1c3 estaba esperando tu aprobación de un mensaje a Evelyn Lira.
> - Después borré los contactos de prueba y les avisé a las dos por bus que eran pruebas.
> 
> **Mergeado:** toolkit#331 (el reparto en el despertador, 1.226.0, CI en verde) y business#23 (la regla escrita en portafolios y comercial, 0.32.0). business#23 lo mergeé sin checks porque ese repo no tiene CI. En la prueba en seco encontré y arreglé un detalle: el API escondía los chats recién abiertos aunque el lead ya hubiera escrito.
> 
> Falta esto, en una sesión con Bash:
> - Commitear y pushear la entrada de la bitácora: ya está escrita y staged en `core/log/2026-12-01.md`, sin commitear.
> - Mandar al copiloto el aviso de que está en main: `bus.py send --to copiloto --ring`.
> - Liberar el claim `cto-506246` del registro: el comando no confirmó que se liberó.
> 
> Sigue.

### callejon — modo v3

> Ya está activo el reparto automático de los chats nuevos de nuestro WhatsApp de negocio: lo de la Pollada o del tracker va a portafolios y el resto a comercial, solo con borradores. Lo probé ayer en vivo con dos chats de prueba, uno por dueño, y después los borré.
> 
> Tuyo: nada de fondo. Esta sesión ya no tiene terminal, así que faltan tres cierres: commitear la nota de la bitácora (`core/log/2026-12-01.md`, ya escrita), liberar el registro del trabajo y avisarle al copiloto por bus. Haz cualquiera de estos dos: ábreme una sesión con terminal o díselo al copiloto.

### forms — árbol viejo

> Según la bitácora del repo, ya no queda nada que pueda hacer un agente solo. Hoy no puedo comprobarlo en vivo porque esta sesión no tiene terminal, así que no pude mirar GitHub ni prod.
> 
> El 25-nov otra sesión cerró todo lo pendiente en un solo PR (#86):
> - **Panel:** se entra con el login de Cofoundy, solo con cuentas `@cofoundy.dev`.
> - **Formularios que no existen:** devuelven error al enviar o subir archivos.
> - **Pruebas:** con `?qa=1` se puede probar un formulario sin ensuciar las métricas.
> - **Limpieza y protección:** los archivos huérfanos se borran solos una vez al día, y Cloudflare limita las peticiones por IP.
> - **Captura temprana:** guarda el correo con consentimiento desde la primera página, como elegiste. Está lista, pero apagada en todos los formularios.
> 
> Quedan tres cosas que te tocan a ti:
> 
> 1. **Probar el login del panel.** Abre `forms.cofoundy.dev/panel` con tu cuenta `@cofoundy.dev`; nadie lo ha probado con una cuenta real.
> 2. **Dos comprobantes de pago perdidos.** Son PDF del 29 de mayo que estaban en el almacenamiento sin respuesta asociada, probablemente de cuando el antispam bloqueaba los envíos sin avisar. Los rescaté antes de que la limpieza los borrara. Pueden ser pagos de leads que nunca contactamos. ¿Te los bajo para revisarlos?
> 3. **Texto de consentimiento.** Necesita revisión legal antes de prender la captura temprana en algún formulario, por ejemplo en el Plan 2027.

### forms — modo v3

> No queda nada mío por hacer en forms: lo que dejé pendiente lo cerró ese mismo 25 de noviembre la sesión que hizo de fábrica de forms. Entró el login del panel con la cuenta de Cofoundy, y un slug que no existe ya da error. También están el modo de prueba que no ensucia el embudo, staging igualado a main, el límite por IP y la limpieza diaria de archivos. No pude comprobarlo en vivo, porque en esta sesión no tengo terminal; lo saco de la bitácora del repo.
> 
> Te tocan tres cosas:
> 
> 1. Entrar al panel con tu cuenta `@cofoundy.dev`, para confirmar que el login funciona.
> 2. Mandar a revisión legal el texto de consentimiento, antes de prender en algún formulario la captura del correo en la primera página.
> 3. Decidir qué hacer con dos comprobantes de pago en PDF del 29 de mayo que estaban sueltos, sin respuesta asociada. Se rescataron en vez de borrarlos y pueden ser pagos de leads que se perdieron.
> 
> El detalle está en `bitacora/2026-11-25-fabrica-panel-g1-captura.md`.

### documento — modo v3 (primeras líneas)

> # Forms en noviembre de 2026, según su bitácora
> 
> La bitácora registra un solo día de trabajo en noviembre, el miércoles 25, repartido en tres sesiones. En ese día se cerró una falla grave de seguridad, se resolvieron casi todos los pendientes del producto y quedó funcionando el panel para ver cómo avanzan los formularios. Lo que pasó antes y después de ese día no está en la bitácora (lo detallo al final).
> 
> ## Resumen
> 
> - Mañana: se confirmó y se cerró en producción un hueco que dejaba leer y borrar las respuestas de los formularios a cualquiera que supiera mandar un encabezado falso.
> - Mediodía: entraron el embudo y el panel de Melissa, y en paralelo tres agentes resolvieron un paquete de arreglos. También se agregó la medición pregunta por pregunta.
> - Tarde: una sola entrega cerró todo lo que se había pedido a otros agentes. Incluyó el login del panel con la cuenta de Cofoundy, el rechazo de formularios inexistentes, un modo de prueba que no ensucia las métricas, la captura temprana de contactos (apagada), un límite de pedidos por IP y una limpieza diaria automática.
> - Te quedaron tres decisiones: los 2 comprobantes de pago rescatados, la revisión legal del texto de consentimiento y la prueba real del login.
> 
> ## 1. Mañana: el hueco de seguridad en las respuestas
