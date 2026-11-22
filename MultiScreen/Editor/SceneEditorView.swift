import SwiftUI

/// Item being edited in the sheet. New items are not yet part of the scene.
struct ItemEditorTarget: Identifiable {
    var item: SceneItem
    var isNew: Bool
    var id: UUID { item.id }
}

/// Edits one scene: grid canvas, grid settings and list of items. Changes are
/// applied immediately, so an active scene updates live on the external display.
struct SceneEditorView: View {
    @Binding var scene: DisplayScene

    @Environment(SceneStore.self) private var store
    @Environment(ExternalDisplayMonitor.self) private var display

    @State private var editorTarget: ItemEditorTarget?
    @State private var livePreview = false

    private var isActive: Bool { store.activeSceneID == scene.id }

    var body: some View {
        Form {
            Section {
                SceneCanvas(
                    scene: scene,
                    aspectRatio: display.aspectRatio,
                    livePreview: livePreview,
                    onAdd: { kind, cell in
                        editorTarget = ItemEditorTarget(
                            item: SceneItem(kind: kind, row: cell.row, column: cell.column),
                            isNew: true
                        )
                    },
                    onEdit: { item in
                        editorTarget = ItemEditorTarget(item: item, isNew: false)
                    },
                    onDelete: { item in
                        scene.removeItem(id: item.id)
                    }
                )
                .listRowInsets(EdgeInsets(top: 12, leading: 12, bottom: 12, trailing: 12))

                Toggle(isOn: $livePreview) {
                    Label("Podgląd na żywo", systemImage: "play.rectangle.on.rectangle")
                }

                showButton
            } footer: {
                Text("Dotknij pustego pola, aby dodać treść. Dotknij elementu, aby go edytować; przytrzymaj, aby usunąć.")
            }

            Section("Scena") {
                TextField("Nazwa", text: $scene.name)
                Stepper("Kolumny: \(scene.columns)", value: columnsBinding, in: 1...DisplayScene.maxDimension)
                Stepper("Wiersze: \(scene.rows)", value: rowsBinding, in: 1...DisplayScene.maxDimension)
                ColorPicker("Tło", selection: backgroundBinding, supportsOpacity: false)
                VStack(alignment: .leading) {
                    Text("Odstęp między polami: \(Int(scene.spacing))")
                    Slider(value: $scene.spacing, in: 0...80, step: 4)
                }
                VStack(alignment: .leading) {
                    Text("Zaokrąglenie rogów: \(Int(scene.cornerRadius))")
                    Slider(value: $scene.cornerRadius, in: 0...80, step: 4)
                }
            }

            if !scene.items.isEmpty {
                Section("Elementy") {
                    ForEach(scene.items) { item in
                        Button {
                            editorTarget = ItemEditorTarget(item: item, isNew: false)
                        } label: {
                            ItemRow(item: item)
                        }
                        .tint(.primary)
                    }
                    .onDelete { scene.items.remove(atOffsets: $0) }
                }
            }
        }
        .navigationTitle(scene.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    store.activate(isActive ? nil : scene.id)
                } label: {
                    Label(isActive ? "Zatrzymaj" : "Wyświetl", systemImage: isActive ? "stop.fill" : "play.fill")
                }
            }
        }
        #if DEBUG
        .onAppear {
            // `-editItem <index>` opens the item editor (screenshots / testing).
            if let index = Int(UserDefaults.standard.string(forKey: "editItem") ?? ""),
               scene.items.indices.contains(index) {
                editorTarget = ItemEditorTarget(item: scene.items[index], isNew: false)
            }
        }
        #endif
        .sheet(item: $editorTarget) { target in
            ItemEditorView(
                scene: scene,
                item: target.item,
                isNew: target.isNew,
                onSave: { scene.upsert($0) },
                onDelete: { scene.removeItem(id: target.item.id) }
            )
        }
    }

    private var showButton: some View {
        Button {
            store.activate(isActive ? nil : scene.id)
        } label: {
            HStack {
                Spacer()
                Label(
                    isActive ? "Zatrzymaj wyświetlanie" : "Wyświetl na ekranie zewnętrznym",
                    systemImage: isActive ? "stop.fill" : "tv"
                )
                .font(.headline)
                .foregroundStyle(isActive ? Color.red : Color.accentColor)
                Spacer()
            }
        }
    }

    private var columnsBinding: Binding<Int> {
        Binding(
            get: { scene.columns },
            set: { scene.resize(rows: scene.rows, columns: $0) }
        )
    }

    private var rowsBinding: Binding<Int> {
        Binding(
            get: { scene.rows },
            set: { scene.resize(rows: $0, columns: scene.columns) }
        )
    }

    private var backgroundBinding: Binding<Color> {
        Binding(
            get: { scene.background.color },
            set: { scene.background = RGBAColor($0) }
        )
    }
}

private struct ItemRow: View {
    let item: SceneItem

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: item.kind.systemImage)
                .frame(width: 28)
                .foregroundStyle(.tint)
            VStack(alignment: .leading, spacing: 2) {
                Text(item.kind.title)
                Text(item.subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer()
            Text(position)
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
        }
    }

    private var position: String {
        let base = "k\(item.column + 1) w\(item.row + 1)"
        if item.rowSpan == 1 && item.columnSpan == 1 { return base }
        return base + " · \(item.columnSpan)×\(item.rowSpan)"
    }
}
