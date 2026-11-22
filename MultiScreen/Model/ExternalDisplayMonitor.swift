import Observation
import UIKit

/// Tracks the external display, from either of the two system mechanisms:
///
/// - iOS 27+: a scene accessory (`ExternalNonInteractiveAccessory`). The system
///   reports availability and the accessory content reports its size.
/// - iOS 17–26: a `windowExternalDisplayNonInteractive` scene connected to
///   `ExternalDisplaySceneDelegate`.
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

    /// Displays connected as `windowExternalDisplayNonInteractive` scenes.
    private(set) var displays: [Display] = []

    /// Whether the system can currently present the scene accessory (iOS 27+).
    private(set) var accessoryAvailable = false
    /// Size reported by the scene accessory content, once it is laid out.
    private(set) var accessoryDisplay: Display?

    var isConnected: Bool { !displays.isEmpty || accessoryAvailable }

    var primary: Display? {
        if let first = displays.first { return first }
        return accessoryAvailable ? accessoryDisplay : nil
    }

    /// Aspect ratio used by the editor preview: the real one when a display is
    /// connected, 16:9 otherwise.
    var aspectRatio: CGFloat {
        guard let size = primary?.size, size.width > 0, size.height > 0 else { return 16.0 / 9.0 }
        return size.width / size.height
    }

    // MARK: Scene based (iOS 17–26)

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

    // MARK: Scene accessory (iOS 27+)

    func accessoryAvailabilityChanged(_ available: Bool) {
        DisplayDiagnostics.log.notice("scene accessory available=\(available)")
        accessoryAvailable = available
        if !available { accessoryDisplay = nil }
        updateIdleTimer()
    }

    func accessoryLayoutChanged(size: CGSize, scale: CGFloat) {
        guard size.width > 0, size.height > 0 else { return }
        DisplayDiagnostics.log.notice("scene accessory size=\(size.width)x\(size.height) scale=\(scale)")
        accessoryDisplay = Display(
            id: ObjectIdentifier(ExternalDisplayMonitor.self),
            size: size,
            pixelSize: CGSize(width: size.width * scale, height: size.height * scale)
        )
    }

    /// Keep the phone awake while presenting – a locked phone turns the
    /// external output off.
    private func updateIdleTimer() {
        UIApplication.shared.isIdleTimerDisabled = isConnected
    }
}
