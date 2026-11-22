import Observation
import UIKit

/// Tracks external displays connected through the
/// `windowExternalDisplayNonInteractive` scene role.
@MainActor
@Observable
final class ExternalDisplayMonitor {
    static let shared = ExternalDisplayMonitor()

    struct Display: Identifiable, Equatable {
        let id: ObjectIdentifier
        /// Size in points (what the layout uses).
        var size: CGSize
        /// Native resolution in pixels.
        var pixelSize: CGSize
    }

    private(set) var displays: [Display] = []

    var isConnected: Bool { !displays.isEmpty }
    var primary: Display? { displays.first }

    /// Aspect ratio used by the editor preview: the real one when a display is
    /// connected, 16:9 otherwise.
    var aspectRatio: CGFloat {
        guard let size = primary?.size, size.width > 0, size.height > 0 else { return 16.0 / 9.0 }
        return size.width / size.height
    }

    func connect(_ scene: UIWindowScene) {
        let screen = scene.screen
        let display = Display(
            id: ObjectIdentifier(scene),
            size: screen.bounds.size,
            pixelSize: screen.currentMode?.size ?? screen.nativeBounds.size
        )
        displays.removeAll { $0.id == display.id }
        displays.append(display)
        updateIdleTimer()
    }

    func disconnect(_ scene: UIWindowScene) {
        displays.removeAll { $0.id == ObjectIdentifier(scene) }
        updateIdleTimer()
    }

    /// Keep the phone awake while presenting – a locked phone turns the
    /// external output off.
    private func updateIdleTimer() {
        UIApplication.shared.isIdleTimerDisabled = isConnected
    }
}
