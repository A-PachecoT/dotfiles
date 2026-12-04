# ¿Seguir con AeroSpace, cambiar o hacer el nuestro? (2026-12-03)

**Veredicto:** quedarnos con AeroSpace, con nuestro parche encima. No hay un gestor de
ventanas para Mac que resuelva el arrastre entre monitores de fábrica, y escribir uno
propio cuesta años de pelear con lo mismo que AeroSpace ya resolvió. «El nuestro» es
AeroSpace parchado: ya está compilado y el parche son 8 líneas.

## Qué pasaba al arrastrar entre monitores (causa, leída en el código)

AeroSpace 0.21.3 (`mouse/moveWithMouse.swift`) cambia la ventana de workspace **mientras
todavía la arrastras**. Eso dispara tres cosas:

1. El foco cae en otra ventana del monitor de origen, y el `move-mouse` de tu config
   llevaba el cursor hasta ella. **Arreglado en la config** (`scripts/aerospace-mouse-follow`).
2. AeroSpace solo sigue la ventana si es la enfocada; al volver al monitor de origen sin
   soltar ya no la reconocía. **Arreglado en la config** para las ventanas en mosaico (el
   script le devuelve el foco a la ventana que arrastras). Probado ida y vuelta en los dos sentidos.
3. Ventanas flotantes: un refresco interno de AeroSpace (`layoutFloatingWindow`) las regresa
   al monitor de su workspace anterior en plena arrastrada. **Solo se arregla en AeroSpace**:
   parche `macos/aerospace/aerospace-dragfix.patch`, ya compilado en `~/src/AeroSpace`.
   Instalar: `scripts/aerospace-dragfix-install` (volver: `--revert`). Pide una vez el permiso
   de Accesibilidad. Revisado contra `main` de AeroSpace al 2026-12-03: sigue igual, nadie lo reportó.

Además, macOS tenía prendido «Arrastrar ventanas al borde para acomodarlas» (el tiling
nativo de Sequoia). Al cruzar el borde entre monitores, macOS proponía su propio acomodo
encima del de AeroSpace. **Apagado** (`com.apple.WindowManager EnableTilingByEdgeDrag` y
`EnableTopTilingByEdgeDrag` = false). Volver: Ajustes → Escritorio y Dock → Ventanas.

## Límites de AeroSpace con lo nativo de macOS

- **Spaces nativos:** AeroSpace no los usa: arma sus propios workspaces y esconde las
  ventanas de los inactivos en una esquina de la pantalla. Lo pensado es tener un solo Space
  por monitor y no tocar los Spaces de macOS.
- **Mission Control:** funciona, pero muestra las ventanas diminutas, porque las escondidas
  se amontonan en la esquina.
- **«Las pantallas tienen Spaces independientes»** (prendido en tu Mac, el default de macOS):
  la propia guía de AeroSpace dice que, con esto prendido, mover ventanas entre monitores no
  lo manejan bien las APIs de Apple y que pueden aparecer problemas raros de foco y de
  rendimiento. Lo recomiendan apagado. Costos: la barra de menú de macOS sale solo en el
  monitor principal (StableBar es aparte y no cambia), y la pantalla completa nativa en un
  monitor deja el otro en negro. Requiere cerrar sesión. **No lo toqué**; es lo siguiente
  que probaría si el arrastre vuelve a fallar.
- **Pantalla completa nativa (el botón verde):** crea un Space aparte; funciona, pero sale
  del modelo de AeroSpace. `alt-ctrl-shift-f` (fullscreen de AeroSpace) es la alternativa.
- **Stage Manager:** no son compatibles; lo tienes apagado.
- **Tiling nativo de macOS (Sequoia en adelante):** compite con AeroSpace; el arrastre al
  borde ya está apagado. Los atajos del menú Ventana → Mover y redimensionar siguen ahí,
  pero sobre ventanas en mosaico AeroSpace las vuelve a acomodar.
- **Raycast Window Management:** lo tienes activo. Sirve para ventanas **flotantes**; sobre
  una en mosaico, AeroSpace la vuelve a poner en su sitio en el siguiente refresco. Con
  AeroSpace conviene usar la extensión de Raycast «AeroSpace» (usa su CLI) en vez de
  «Window Management». Ojo con choques de atajos: Raycast escucha teclas globales.
- **Cmd-Tab / Dock:** funciona; ir a una app de otro workspace cambia de workspace.
- **Redimensionar con el mouse:** solo por teclado o por el borde de la ventana; no hay
  «modificador + arrastrar» como en Hyprland.
- **Proyecto:** beta pública (antes del 1.0), un mantenedor principal, 24 mil estrellas y
  commits hasta fines de noviembre de 2026. La última versión publicada es de julio de 2026.
  Usa una sola API privada; no pide apagar SIP.

## Alternativas (23 gestores en mosaico listados en macoswm.com)

Ninguno documenta un arrastre entre monitores mejor resuelto. Los que valen la pena:

- **yabai:** usa los Spaces nativos de verdad (el arrastre entre monitores es el de macOS),
  pero para mover ventanas entre Spaces y quitar animaciones pide apagar parte de SIP. Es un
  retroceso de seguridad y de mantenimiento en cada update de macOS.
- **Rift** (Rust, 2,8 mil estrellas): i3, BSP, columnas tipo niri, con animaciones. Funciona
  con Spaces independientes por monitor y no pide apagar SIP, pero se apoya en APIs privadas
  y sigue en beta. El README no dice nada del arrastre. Es el candidato más serio si algún día
  cambiamos.
- **Paneru** (Rust, 2,5 mil estrellas): tira horizontal infinita tipo niri; es el único que
  documenta arrastrar una ventana por la barra de título a otro monitor. Pide el monitor
  secundario arriba o abajo del principal, no al lado como el tuyo.
- **OmniWM:** columnas tipo niri más BSP estilo Hyprland. Solo macOS 26+ y Apple Silicon
  (tú tienes 27). Pide los Spaces independientes prendidos. Es joven y el README advierte de
  cuentas falsas que se hacen pasar por el autor.
- **Glide:** sobre Spaces nativos; al activarlo en un Space redimensiona todo y no guarda el
  estado al reiniciar.
- **Amethyst:** el más simple y estable, con layouts dinámicos, pero menos potente que
  AeroSpace (no tiene árbol i3 ni workspaces propios).

## ¿Hacemos el nuestro?

No desde cero. Lo difícil de un gestor de ventanas en Mac no es el layout; es lidiar con la
API de Accesibilidad, los Spaces, la pantalla completa, los popups y los cientos de apps que
se portan raro. Por eso hay 23 proyectos y casi todos en beta. Sí hacemos «el nuestro» encima
de AeroSpace (licencia MIT): un fork con nuestros parches, compilado en local, y mandarles
los arreglos para no cargarlos para siempre.

## Siguientes pasos

1. Instalar el AeroSpace parchado: `scripts/aerospace-dragfix-install` y dar el permiso de
   Accesibilidad. Necesita a André.
2. Mandar el parche a AeroSpace (por Discussions, el canal que usan): es un envío externo,
   pide el OK de André.
3. Si el arrastre todavía hace algo raro: apagar «Las pantallas tienen Spaces independientes»
   y cerrar sesión.
4. Cambiar el Window Management de Raycast por la extensión «AeroSpace».

Fuentes: guía de AeroSpace (`docs/guide.adoc`, secciones «Emulation of virtual workspaces» y
«A note on Displays have separate Spaces»), https://macoswm.com, READMEs de
github.com/acsandmann/rift, github.com/karinushka/paneru, github.com/glide-wm/glide y
github.com/BarutSRB/OmniWM.
