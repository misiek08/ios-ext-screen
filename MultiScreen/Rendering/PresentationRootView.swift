import SwiftUI

enum PresentationWindow {
    static let id = "presentation"
}

/// What the external display (or the iPad presentation window) shows: the
/// active scene, or an idle screen.
struct PresentationRootView: View {
    @Environment(SceneStore.self) private var store

    var body: some View {
        ZStack {
            Color.black
            if let scene = store.activeScene {
                SceneRenderView(scene: scene, live: true)
                    .id(scene.id)
                    .transition(.opacity)
            } else {
                IdleView()
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.6), value: store.activeSceneID)
        .ignoresSafeArea()
        .statusBarHidden()
        .persistentSystemOverlays(.hidden)
    }
}

private struct IdleView: View {
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "rectangle.split.3x3")
                .font(.system(size: 64, weight: .thin))
            Text("Multi Screen")
                .font(.title.weight(.semibold))
            Text("Wybierz scenę na iPhonie lub iPadzie")
                .font(.title3)
        }
        .foregroundStyle(.white.opacity(0.35))
    }
}
