import AVFoundation
import SwiftUI

@main
struct MultiScreenApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var store = SceneStore.shared
    @State private var display = ExternalDisplayMonitor.shared

    init() {
        // Video sound plays even with the silent switch on.
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback, options: [.mixWithOthers])
        #if DEBUG
        DemoSeed.applyLaunchArguments(to: SceneStore.shared)
        #endif
    }

    var body: some Scene {
        // Control UI on the iPhone / iPad screen.
        WindowGroup {
            Group {
                #if DEBUG
                if ProcessInfo.processInfo.arguments.contains("-presentationPreview") {
                    // Shows what the external display renders, for testing
                    // without a physical monitor.
                    PresentationRootView()
                        .aspectRatio(16.0 / 9.0, contentMode: .fit)
                } else {
                    SceneListView()
                }
                #else
                SceneListView()
                #endif
            }
            .environment(store)
            .environment(display)
            .externalDisplayAccessory(store: store, display: display)
        }

        // iPad only: a regular window showing the presentation, which can be
        // dragged to an external display when Stage Manager extends the desktop.
        WindowGroup("Prezentacja", id: PresentationWindow.id) {
            PresentationRootView()
                .environment(store)
                .environment(display)
        }
    }
}
