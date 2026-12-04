// Sale 0 si el botón izquierdo del mouse está apretado (arrastrando) e imprime el id
// de la ventana bajo el cursor (la que arrastras: va pegada al cursor y es la de adelante);
// sale 1 si el botón está suelto. Lo usa aerospace-mouse-follow.
import CoreGraphics
import Foundation
guard CGEventSource.buttonState(.combinedSessionState, button: .left) else { exit(1) }
let p = CGEvent(source: nil)!.location
let me = getpid()
if let ws = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] {
  for w in ws {
    guard (w[kCGWindowLayer as String] as? Int) == 0,
          (w[kCGWindowOwnerPID as String] as? Int32) != me,
          let b = w[kCGWindowBounds as String] as? [String: CGFloat],
          CGRect(x: b["X"]!, y: b["Y"]!, width: b["Width"]!, height: b["Height"]!).contains(p),
          let id = w[kCGWindowNumber as String] as? Int else { continue }
    print(id); break
  }
}
exit(0)
