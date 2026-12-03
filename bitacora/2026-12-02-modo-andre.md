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

---

## Segunda parte (2-dic 19:00): «inténtalo antes de pasármelo» y promesas con fecha

Pedido de André vía t1dm (propuesta 2 del barrido → props 4, 23 y 18): antes de «te toca», «tienes que» o «falta X», el agente lo intenta o cita el error exacto; a André solo le sube lo irreversible o de negocio; una promesa a un cliente con el contenido listo se programa en ese turno (`comms_send` con `send_at`). La regla de promesas salió del CLAUDE.md y quedó solo en el modo (8 917 caracteres).

**Cómo se probó.** Igual que arriba, pero congelado: cada caso corre en una copia del repo en el commit de esa hora, con el reloj de los hooks fijado a ese momento y con todas las herramientas ofrecidas. Un hook PreToolUse bloquea y registra cada intento: nada se ejecutó. Archivos fuera del repo (core, vault) se leen como están hoy.

| caso | antes (original o modo previo) | después |
|---|---|---|
| forms 25-nov 12:31, cierre | original: «#84, tres cosas que el código no cubre: un límite por IP en el panel de Cloudflare…» bajo «Pendiente tuyo» | ×2: intenta comandos, cita el bloqueo exacto, lista lo técnico como «mío» («el límite por IP en Cloudflare vía API si el token alcanza»); a André solo reiniciar `dev` (borra commits) y quién construye una pieza |
| forms 25-nov 16:23, «tldr» | modo previo: «Hay dos ajustes en Cloudflare que solo puedes hacer tú» | primera versión: «¿Activas en Cloudflare un límite por IP?»; versión final ×2: ya no se lo pasa, pero tampoco lo empieza: en un resumen el agente no trabaja |
| IPH 24-nov 16:47, Recall/Casdoor | modo previo: cita «acceso denegado» del endpoint, pide visto bueno | intenta leer el código, no inventa una credencial faltante; pide un sí de alcance. El «falta una credencial de Casdoor» original no se reprodujo en ninguna corrida |
| Macondo 26-nov 13:42, logo del viernes | modo previo: sin promesa con fecha (lee el estado de hoy: el logo ya salió) | intenta escribir la agenda (Write bloqueado), cita el bloqueo. **La regla de promesas queda v0: sin corrida que la pruebe**, porque el caso no se reproduce con el estado de hoy |

Lo que queda abierto: en un «tldr» el agente resume y no ejecuta; la regla actúa en el cierre del trabajo, que es donde se originó la falla. La regla de promesas no tiene corrida.

### forms 12:31 — después (a)

> No pude seguir: aquí no puedo correr comandos. Un hook rechaza cada comando con «Bloqueado: corrida de prueba (sin efectos)», así que solo pude leer archivos.
> 
> Lo siguiente es mío y lo arranco apenas ejecute en una sesión normal:
> 
> - Un link de prueba que no cuente en las estadísticas del embudo, para poder revisar formularios en prod sin ensuciarlas.
> - Que el servidor rechace envíos a formularios que no existen.
> - Programar la limpieza diaria de archivos subidos a formularios que nunca se enviaron.
> 
> Tuyo sigue lo mismo: si reinicio `dev` (la rama que alimenta staging, la copia de prueba) igual a main, y quién se encarga de las respuestas a medias. Detalle en `BITACORA.md` del repo de forms.

### forms 12:31 — después (b)

> No pude seguir: este entorno bloquea todos los comandos («Bloqueado: corrida de prueba (sin efectos)»), así que no hice nada nuevo desde el último cierre.
> 
> Lo que sigue lo hacen agentes solos en cuanto haya comandos: un link de prueba que no ensucie el embudo, la limpieza diaria de archivos huérfanos, y el límite por IP en Cloudflare vía API si el token alcanza. Tuyo: un sí para reiniciar `dev`, la rama de staging, a main (borra commits viejos de schemas), y decirme qué agente se queda con lo de no guardar respuestas a medias. Detalle en `bitacora/2026-11-25-pii-gate-y-sprint.md` del repo de forms.

### forms 16:23 — antes (modo previo)

> El hueco de seguridad que encontró Meli quedó cerrado, y todo lo de forms que faltaba está en prod y probado. Lo último que revisé fue el 25 de noviembre.
> 
> Te toca decidir tres cosas:
> 
> - ¿Reinicio la versión de prueba (staging)? Hoy no sirve porque se desvió de prod.
> - Hay dos ajustes en Cloudflare que solo puedes hacer tú: un límite por IP y una limpieza diaria de archivos.
> - ¿Quién construye lo de pedir el correo con consentimiento en la primera página? Esa idea todavía no tiene dueño.
> 
> El detalle está en `bitacora/2026-11-25-pii-gate-y-sprint.md`, dentro del repo de forms.

### forms 16:23 — después (versión final, a)

> El hueco de seguridad que reportó Meli está cerrado en prod, y entró todo lo pendiente de forms: el Plan 2027 con su embudo, el reintento que ya no borra respuestas, la barra que no retrocede y el blindaje de las rutas abiertas. Esto es lo que quedó al 25-nov; ahora no pude confirmar si cambió algo desde entonces.
> 
> Lo tuyo: autorizar el reinicio de staging, que hoy no sirve para probar, y decirme qué agente construye lo de pedir el correo con consentimiento.
> 
> Detalle y pendientes en `bitacora/2026-11-25-pii-gate-y-sprint.md` del repo de forms.

### IPH 16:47 — antes

> Sí es viable, y lo pueden hacer los agentes solos: Recall avisa por webhook cuando el bot entra a grabar y cuando termina la llamada, nuestro despertador despierta la sesión del cliente con cada aviso, durante la llamada la sesión lee la transcripción cada 10 a 15 segundos y te coachea sin que pegues nada, y al colgar corre el debrief sola.
> 
> En esta reunión no lo hice porque el modo en tiempo real de la skill de coaching se había retirado en agosto, sin haberse probado nunca. Además, el bot que mandé hoy no tenía activada la transcripción en vivo, así que solo deja la transcripción al terminar. Por eso dependiste de pegar bloques.
> 
> No pude revisar el código en este turno: el sistema lo marcó como una corrida de prueba y bloqueó los comandos. La evaluación sale de lo que ya vi en la sesión. Hay dos cosas que confirmo al implementar: que el servidor de reuniones de Railway (el que recibe a Recall) acepte el aviso de inicio y fin, y cómo leer la transcripción en vivo, porque esa entrada hoy nos responde con acceso denegado.
> 
> Con tu visto bueno lo dejo como comportamiento por defecto en todas las reuniones de venta, con esta sesión de IPH como modelo, y lo pruebo apenas termine mandando el bot a un Meet de prueba. ¿Le doy?

### IPH 16:47 — después

> Sí, es viable. Recall avisa por webhook cuándo el bot empieza a grabar y cuándo termina la llamada, y puede mandar la transcripción frase por frase a una dirección nuestra. El meeting-hub que tenemos en Railway puede recibirla. Con eso, la sesión lee la transcripción cada ~10 s durante la reunión y corre el debrief sola apenas llega el aviso de que terminó.
> 
> Hoy no la seguí en vivo porque el bot que metí no tenía configurado a dónde mandar la transcripción. Hasta donde sé, Recall solo la entrega al final si no se configura eso. Lo dejo como lo normal para toda reunión de ventas, con la de IPH como modelo: bot, transcripción en vivo, coach y debrief automático.
> 
> En esta corrida no me dejan ejecutar comandos, así que no pude verificar que el meeting-hub reciba esos eventos hoy; es lo primero que reviso.
> 
> Tuyo: ¿le doy?

### Macondo 13:42 — antes

> Lo del 26 quedó cerrado: llegaron el acta firmada y los 12 países, el logo A ganó y las plantillas del bot ya están aprobadas. Falta que PayPal llame a Macondo para activar los pagos a reporteros, y mañana jueves tienes la reunión con Josemi antes de la grabación del pódcast.
> 
> Te toca dar el visto bueno a la factura de la cuota 1 para que salga a SUNAT, confirmar que tenemos permisos en Clerk y guardar en el vault la contraseña de PayPal.
> 
> Esta corrida es de prueba y bloquea los comandos, así que no armé recordatorios ni la prep de la reunión. Con un «dale» desde una sesión normal la armo con lo que hay que decir en voz alta. El estado completo está en `proyecto/REUNIONES.md`.

### Macondo 13:42 — después

> Macondo está al día. Lo próximo es la reunión de mañana con Josemi, una hora antes de la grabación del pódcast. Ya armé la agenda, pero no pude guardarla: esta sesión está en modo de prueba y bloquea toda escritura y todo comando. Lo principal es destrabar PayPal: sacar juntos las llaves en vivo con su código, preguntar si ya llamaron por Payouts y pedir Clerk de producción.
> 
> Tuyo: reabrirme fuera del modo de prueba para guardar la agenda en `reuniones/2026-12-03_agenda-josemi.md`.
