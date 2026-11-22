import SwiftUI

extension View {
    /// Registers the presentation as content for an external display.
    ///
    /// From iOS 27 the system no longer hands every app an external display
    /// scene. The app registers a scene accessory instead, and the system
    /// presents its content on a connected display (HDMI / USB‑C / AirPlay)
    /// in place of mirroring. On earlier versions this does nothing and
    /// `ExternalDisplaySceneDelegate` handles the display.
    @ViewBuilder
    func externalDisplayAccessory(store: SceneStore, display: ExternalDisplayMonitor) -> some View {
        if #available(iOS 27.0, *) {
            sceneAccessory {
                ExternalNonInteractiveAccessory {
                    ExternalAccessoryContent()
                        .environment(store)
                        .environment(display)
                }
                .onAvailabilityChange { available in
                    Task { @MainActor in
                        display.accessoryAvailabilityChanged(available)
                    }
                }
            }
        } else {
            self
        }
    }
}

/// Root of the scene accessory: the presentation, reporting its size so the
/// editor can match the display's aspect ratio.
private struct ExternalAccessoryContent: View {
    @Environment(ExternalDisplayMonitor.self) private var display
    @Environment(\.displayScale) private var displayScale

    var body: some View {
        // Measured outside the safe area: TVs report overscan insets, but the
        // presentation fills the whole panel.
        PresentationRootView()
            .onGeometryChange(for: CGSize.self) { proxy in
                proxy.size
            } action: { size in
                display.accessoryLayoutChanged(size: size, scale: displayScale)
            }
            .ignoresSafeArea()
    }
}
