import UIKit

final class AppDelegate: NSObject, UIApplicationDelegate {
    /// Routes external display sessions (HDMI / USB-C / AirPlay mirroring) to
    /// our own scene delegate. All other sessions are handled by SwiftUI.
    func application(
        _ application: UIApplication,
        configurationForConnecting connectingSceneSession: UISceneSession,
        options: UIScene.ConnectionOptions
    ) -> UISceneConfiguration {
        let configuration = UISceneConfiguration(name: nil, sessionRole: connectingSceneSession.role)
        if connectingSceneSession.role == .windowExternalDisplayNonInteractive {
            configuration.delegateClass = ExternalDisplaySceneDelegate.self
        }
        return configuration
    }
}
