import SwiftUI
import UIKit

/// Owns the window on the external display. Instead of mirroring the phone,
/// the display shows `PresentationRootView` with the active scene.
final class ExternalDisplaySceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?

    func scene(
        _ scene: UIScene,
        willConnectTo session: UISceneSession,
        options connectionOptions: UIScene.ConnectionOptions
    ) {
        DisplayDiagnostics.describe("ExternalDisplaySceneDelegate willConnect", scene)
        guard let windowScene = scene as? UIWindowScene else { return }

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

    func sceneDidDisconnect(_ scene: UIScene) {
        if let windowScene = scene as? UIWindowScene {
            ExternalDisplayMonitor.shared.disconnect(windowScene)
        }
        window = nil
    }
}
