import OSLog
import UIKit

/// Logs scene and screen lifecycle events, to diagnose external display issues.
/// View with Console.app (subsystem `eu.misiek08.MultiScreen`) or
/// `devicectl device process launch --console` with `OS_ACTIVITY_DT_MODE=enable`.
enum DisplayDiagnostics {
    static let log = Logger(subsystem: "eu.misiek08.MultiScreen", category: "display")

    @MainActor
    static func start() {
        let center = NotificationCenter.default
        center.addObserver(forName: UIScene.willConnectNotification, object: nil, queue: .main) { note in
            MainActor.assumeIsolated { describe("scene willConnect", note.object as? UIScene) }
        }
        center.addObserver(forName: UIScene.didActivateNotification, object: nil, queue: .main) { note in
            MainActor.assumeIsolated {
                describe("scene didActivate", note.object as? UIScene)
                logSessions("after activate")
            }
        }
        center.addObserver(forName: UIScene.didDisconnectNotification, object: nil, queue: .main) { note in
            MainActor.assumeIsolated { describe("scene didDisconnect", note.object as? UIScene) }
        }
        center.addObserver(forName: UIScreen.didConnectNotification, object: nil, queue: .main) { _ in
            MainActor.assumeIsolated {
                log.notice("screen didConnect, screens: \(UIScreen.screens.count)")
                logSessions("after screen connect")
            }
        }
        center.addObserver(forName: UIScreen.didDisconnectNotification, object: nil, queue: .main) { _ in
            MainActor.assumeIsolated { log.notice("screen didDisconnect, screens: \(UIScreen.screens.count)") }
        }
        log.notice("diagnostics started, screens: \(UIScreen.screens.count)")
        logSessions("launch")
    }

    @MainActor
    static func logSessions(_ context: String) {
        let app = UIApplication.shared
        log.notice("\(context, privacy: .public): supportsMultipleScenes=\(app.supportsMultipleScenes) openSessions=\(app.openSessions.count) connectedScenes=\(app.connectedScenes.count)")
        for session in app.openSessions {
            let config = session.configuration
            let delegate = config.delegateClass.map { String(describing: $0) } ?? "nil"
            log.notice("  session \(session.persistentIdentifier, privacy: .public) role=\(session.role.rawValue, privacy: .public) config=\(config.name ?? "nil", privacy: .public) delegateClass=\(delegate, privacy: .public) scene=\(session.scene == nil ? "nil" : "yes", privacy: .public)")
        }
    }

    @MainActor
    static func describe(_ event: String, _ scene: UIScene?) {
        guard let scene else {
            log.notice("\(event): no scene")
            return
        }
        let role = scene.session.role.rawValue
        let delegate = scene.delegate.map { String(describing: type(of: $0)) } ?? "nil"
        let screen = (scene as? UIWindowScene).map { "\($0.screen.bounds.size)" } ?? "-"
        log.notice("\(event): role=\(role, privacy: .public) delegate=\(delegate, privacy: .public) screen=\(screen, privacy: .public)")
    }
}
