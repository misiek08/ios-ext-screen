import UIKit

final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        DisplayDiagnostics.start()
        NotificationCenter.default.addObserver(
            forName: UIScene.willConnectNotification,
            object: nil,
            queue: .main
        ) { note in
            guard let scene = note.object as? UIScene else { return }
            MainActor.assumeIsolated {
                ExternalDisplaySceneDelegate.adoptIfNeeded(scene)
            }
        }
        return true
    }

    /// Routes external display sessions (HDMI / USB-C / AirPlay mirroring) to
    /// our own scene delegate. All other sessions are handled by SwiftUI.
    func application(
        _ application: UIApplication,
        configurationForConnecting connectingSceneSession: UISceneSession,
        options: UIScene.ConnectionOptions
    ) -> UISceneConfiguration {
        DisplayDiagnostics.log.notice("configurationForConnecting role=\(connectingSceneSession.role.rawValue, privacy: .public)")
        let configuration = UISceneConfiguration(name: nil, sessionRole: connectingSceneSession.role)
        if connectingSceneSession.role == .windowExternalDisplayNonInteractive {
            configuration.delegateClass = ExternalDisplaySceneDelegate.self
        }
        return configuration
    }
}
