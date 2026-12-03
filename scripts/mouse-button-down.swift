// Sale 0 si el botón izquierdo del mouse está apretado (arrastrando), 1 si no.
// Lo usa aerospace-mouse-follow para no teletransportar el cursor a media arrastrada.
import CoreGraphics
import Foundation
exit(CGEventSource.buttonState(.combinedSessionState, button: .left) ? 0 : 1)
