import SwiftUI
import UIKit

/// Owns the window on the external display. Instead of mirroring the phone,
/// the display shows `PresentationRootView` with the active scene.
///
/// Normally UIKit creates this delegate from the Info.plist scene configuration
/// (or `AppDelegate`). With the SwiftUI app lifecycle the external display
/// scene can still arrive without a delegate, so `adoptIfNeeded` attaches one
/// from `UIScene.willConnectNotification`, before the system gives up on the
/// scene and falls back to mirroring.
final class ExternalDisplaySceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?

    /// Delegates attached manually. `UIScene.delegate` is not guaranteed to
    /// retain them, so they are kept alive here until the scene disconnects.
    @MainActor private static var adopted: [ObjectIdentifier: ExternalDisplaySceneDelegate] = [:]

    func scene(
        _ scene: UIScene,
        willConnectTo session: UISceneSession,
        options connectionOptions: UIScene.ConnectionOptions
    ) {
        DisplayDiagnostics.describe("ExternalDisplaySceneDelegate willConnect", scene)
        guard let windowScene = scene as? UIWindowScene else { return }
        attach(to: windowScene)
    }

    func sceneDidDisconnect(_ scene: UIScene) {
        DisplayDiagnostics.describe("ExternalDisplaySceneDelegate didDisconnect", scene)
        if let windowScene = scene as? UIWindowScene {
            ExternalDisplayMonitor.shared.disconnect(windowScene)
        }
        window = nil
        Self.adopted[ObjectIdentifier(scene)] = nil
    }

    private func attach(to windowScene: UIWindowScene) {
        let root = PresentationRootView()
            .environment(SceneStore.shared)
            .environment(ExternalDisplayMonitor.shared)
        let host = UIHostingController(rootView: root)
        host.view.backgroundColor = .black

        let window = UIWindow(windowScene: windowScene)
        window.backgroundColor = .black
        window.rootViewController = host
        window.isHidden = false
        self.window = window

        ExternalDisplayMonitor.shared.connect(windowScene)
    }

    /// Attaches a delegate and window to an external display scene that
    /// UIKit connected without one.
    @MainActor
    static func adoptIfNeeded(_ scene: UIScene) {
        // iOS 27+ presents the scene accessory instead; the delegate-less
        // scene seen there is the system mirror, which must be left alone.
        if #available(iOS 27.0, *) { return }
        guard scene.session.role == .windowExternalDisplayNonInteractive,
              scene.delegate == nil,
              let windowScene = scene as? UIWindowScene else { return }
        DisplayDiagnostics.describe("adopting external scene", scene)
        let delegate = ExternalDisplaySceneDelegate()
        adopted[ObjectIdentifier(scene)] = delegate
        scene.delegate = delegate
        delegate.attach(to: windowScene)
    }
}
