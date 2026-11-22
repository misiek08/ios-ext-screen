import SwiftUI

/// Root of the control UI: display status and list of scenes.
struct SceneListView: View {
    @Environment(SceneStore.self) private var store
    @Environment(ExternalDisplayMonitor.self) private var display
    @Environment(\.openWindow) private var openWindow

    @State private var selection: UUID?

    var body: some View {
        NavigationSplitView {
            List(selection: $selection) {
                Section {
                    DisplayStatusView()
                }

                Section("Sceny") {
                    if store.scenes.isEmpty {
                        emptyState
                    }
                    ForEach(store.scenes) { scene in
                        NavigationLink(value: scene.id) {
                            SceneRow(scene: scene)
                        }
                        .swipeActions(edge: .leading) {
                            showButton(for: scene).tint(.green)
                        }
                        .swipeActions(edge: .trailing) {
                            Button(role: .destructive) { delete(scene.id) } label: {
                                Label("Usuń", systemImage: "trash")
                            }
                            Button { store.duplicate(scene.id) } label: {
                                Label("Duplikuj", systemImage: "plus.square.on.square")
                            }
                            .tint(.indigo)
                        }
                        .contextMenu {
                            showButton(for: scene)
                            Button { store.duplicate(scene.id) } label: {
                                Label("Duplikuj", systemImage: "plus.square.on.square")
                            }
                            Button(role: .destructive) { delete(scene.id) } label: {
                                Label("Usuń", systemImage: "trash")
                            }
                        }
                    }
                    .onMove { store.move(fromOffsets: $0, toOffset: $1) }
                }
            }
            .navigationTitle("Multi Screen")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        selection = store.addScene().id
                    } label: {
                        Label("Nowa scena", systemImage: "plus")
                    }
                }
                if UIDevice.current.userInterfaceIdiom == .pad, UIApplication.shared.supportsMultipleScenes {
                    ToolbarItem(placement: .secondaryAction) {
                        Button {
                            openWindow(id: PresentationWindow.id)
                        } label: {
                            Label("Otwórz okno prezentacji", systemImage: "macwindow.badge.plus")
                        }
                    }
                }
            }
        } detail: {
            if let selection, let binding = store.binding(for: selection) {
                SceneEditorView(scene: binding)
            } else {
                ContentUnavailableView(
                    "Wybierz scenę",
                    systemImage: "rectangle.split.3x3",
                    description: Text("Wybierz scenę z listy albo utwórz nową.")
                )
            }
        }
        #if DEBUG
        .onAppear {
            if ProcessInfo.processInfo.arguments.contains("-openFirstScene") {
                selection = store.scenes.first?.id
            }
        }
        #endif
    }

    private var emptyState: some View {
        VStack(spacing: 8) {
            Image(systemName: "rectangle.split.3x3")
                .font(.largeTitle)
                .foregroundStyle(.secondary)
            Text("Brak scen")
                .font(.headline)
            Text("Utwórz scenę, rozmieść na siatce zdjęcia, wideo, pokazy slajdów lub strony WWW i wyświetl ją na ekranie zewnętrznym.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Button("Utwórz scenę") {
                selection = store.addScene().id
            }
            .buttonStyle(.borderedProminent)
            .padding(.top, 4)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
    }

    private func showButton(for scene: DisplayScene) -> some View {
        let isActive = store.activeSceneID == scene.id
        return Button {
            store.activate(isActive ? nil : scene.id)
        } label: {
            if isActive {
                Label("Zatrzymaj", systemImage: "stop.fill")
            } else {
                Label("Wyświetl", systemImage: "play.fill")
            }
        }
    }

    private func delete(_ id: UUID) {
        if selection == id { selection = nil }
        store.delete(id)
    }
}

private struct SceneRow: View {
    let scene: DisplayScene

    @Environment(SceneStore.self) private var store
    @Environment(ExternalDisplayMonitor.self) private var display

    private var isActive: Bool { store.activeSceneID == scene.id }

    var body: some View {
        HStack(spacing: 12) {
            SceneRenderView(scene: scene, live: false)
                .aspectRatio(display.aspectRatio, contentMode: .fit)
                .frame(width: 96)
                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .strokeBorder(isActive ? Color.green : Color.secondary.opacity(0.3), lineWidth: isActive ? 2 : 1)
                }

            VStack(alignment: .leading, spacing: 4) {
                Text(scene.name)
                    .font(.headline)
                    .lineLimit(2)
                Text(scene.summary)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if isActive {
                    Label("Na ekranie", systemImage: "dot.radiowaves.left.and.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.green)
                }
            }

            Spacer(minLength: 0)

            Button {
                store.activate(isActive ? nil : scene.id)
            } label: {
                Image(systemName: isActive ? "stop.fill" : "play.fill")
                    .frame(width: 20, height: 20)
            }
            .buttonStyle(.bordered)
            .tint(isActive ? .red : .green)
            .accessibilityLabel(isActive ? "Zatrzymaj" : "Wyświetl")
        }
        .padding(.vertical, 4)
    }
}
