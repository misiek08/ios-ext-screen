import PhotosUI
import SwiftUI
import UniformTypeIdentifiers

/// Sheet for adding or editing a single grid item. Works on a draft copy and
/// hands the result back through `onSave`.
struct ItemEditorView: View {
    let scene: DisplayScene
    let isNew: Bool
    var onSave: (SceneItem) -> Void
    var onDelete: () -> Void

    @Environment(\.dismiss) private var dismiss

    @State private var draft: SceneItem
    @State private var urlText: String
    @State private var photoSelection: PhotosPickerItem?
    @State private var photoSelections: [PhotosPickerItem] = []
    @State private var showsFileImporter = false
    @State private var isImporting = false
    @State private var importError: String?

    init(
        scene: DisplayScene,
        item: SceneItem,
        isNew: Bool,
        onSave: @escaping (SceneItem) -> Void,
        onDelete: @escaping () -> Void
    ) {
        self.scene = scene
        self.isNew = isNew
        self.onSave = onSave
        self.onDelete = onDelete
        _draft = State(initialValue: item)
        _urlText = State(initialValue: item.url?.absoluteString ?? "")
    }

    private var placementProblem: String? { scene.placementProblem(for: draft) }
    private var canSave: Bool { draft.isContentValid && placementProblem == nil && !isImporting }

    var body: some View {
        NavigationStack {
            Form {
                switch draft.kind {
                case .image: imageSection
                case .video: videoSection
                case .slideshow: slideshowSections
                case .web: webSections
                }

                if draft.kind != .web {
                    fitSection
                }

                placementSection

                if !isNew {
                    Section {
                        Button(role: .destructive) {
                            onDelete()
                            dismiss()
                        } label: {
                            Label("Usuń element", systemImage: "trash")
                        }
                    }
                }
            }
            .navigationTitle(isNew ? "Dodaj: \(draft.kind.title)" : draft.kind.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Anuluj") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(isNew ? "Dodaj" : "Zapisz") {
                        onSave(draft)
                        dismiss()
                    }
                    .disabled(!canSave)
                }
            }
            .overlay {
                if isImporting {
                    ProgressView("Importowanie…")
                        .padding(24)
                        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
                }
            }
            .onChange(of: photoSelection) { _, item in
                guard let item else { return }
                photoSelection = nil
                Task { await importFromPhotos([item]) }
            }
            .onChange(of: photoSelections) { _, items in
                guard !items.isEmpty else { return }
                photoSelections = []
                Task { await importFromPhotos(items) }
            }
            .fileImporter(
                isPresented: $showsFileImporter,
                allowedContentTypes: draft.kind == .video ? [.movie] : [.image],
                allowsMultipleSelection: draft.kind == .slideshow
            ) { result in
                switch result {
                case .success(let urls):
                    Task { await importFromFiles(urls) }
                case .failure(let error):
                    importError = error.localizedDescription
                }
            }
            .alert(
                "Import nie powiódł się",
                isPresented: Binding(get: { importError != nil }, set: { if !$0 { importError = nil } }),
                presenting: importError
            ) { _ in
                Button("OK", role: .cancel) {}
            } message: { message in
                Text(message)
            }
        }
    }

    // MARK: - Content sections

    private var imageSection: some View {
        Section("Zdjęcie") {
            if let name = draft.media.first {
                MediaPreview(fileName: name, kind: .image)
            }
            PhotosPicker(selection: $photoSelection, matching: .images) {
                Label(draft.media.isEmpty ? "Wybierz ze Zdjęć" : "Zmień zdjęcie", systemImage: "photo.on.rectangle")
            }
            Button {
                showsFileImporter = true
            } label: {
                Label("Wybierz z Plików", systemImage: "folder")
            }
        }
    }

    @ViewBuilder
    private var videoSection: some View {
        Section("Wideo") {
            if let name = draft.media.first {
                MediaPreview(fileName: name, kind: .video)
            }
            PhotosPicker(selection: $photoSelection, matching: .videos) {
                Label(draft.media.isEmpty ? "Wybierz ze Zdjęć" : "Zmień wideo", systemImage: "video.badge.plus")
            }
            Button {
                showsFileImporter = true
            } label: {
                Label("Wybierz z Plików", systemImage: "folder")
            }
        }
        Section("Odtwarzanie") {
            Toggle("Zapętl", isOn: $draft.loop)
            Toggle("Wycisz dźwięk", isOn: $draft.muted)
        }
    }

    @ViewBuilder
    private var slideshowSections: some View {
        Section {
            ForEach(Array(draft.media.enumerated()), id: \.element) { index, name in
                HStack(spacing: 12) {
                    StoredImageView(fileName: name, fit: .fill, pixelSize: 160)
                        .frame(width: 72, height: 44)
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                    Text("Zdjęcie \(index + 1)")
                }
            }
            .onDelete { draft.media.remove(atOffsets: $0) }
            .onMove { draft.media.move(fromOffsets: $0, toOffset: $1) }

            PhotosPicker(
                selection: $photoSelections,
                maxSelectionCount: nil,
                selectionBehavior: .ordered,
                matching: .images
            ) {
                Label("Dodaj ze Zdjęć", systemImage: "photo.badge.plus")
            }
            Button {
                showsFileImporter = true
            } label: {
                Label("Dodaj z Plików", systemImage: "folder.badge.plus")
            }
        } header: {
            Text("Zdjęcia (\(draft.media.count))")
        } footer: {
            Text("Przesuń w lewo, aby usunąć. Przytrzymaj i przeciągnij, aby zmienić kolejność.")
        }

        Section("Pokaz") {
            Stepper("Czas jednego zdjęcia: \(Int(draft.interval)) s", value: $draft.interval, in: 1...600)
            Toggle("Losowa kolejność", isOn: $draft.shuffle)
        }
    }

    @ViewBuilder
    private var webSections: some View {
        Section {
            TextField("https://example.com", text: $urlText)
                .keyboardType(.URL)
                .textContentType(.URL)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .onChange(of: urlText) { _, text in
                    draft.url = WebAddress.normalize(text)
                }
        } header: {
            Text("Adres strony")
        } footer: {
            if !urlText.isEmpty && draft.url == nil {
                Text("Nieprawidłowy adres.").foregroundStyle(.red)
            } else if let url = draft.url, url.absoluteString != urlText {
                Text("Zostanie otwarty: \(url.absoluteString)")
            }
        }

        Section {
            Stepper(
                "Powiększenie: \(Int((draft.zoom * 100).rounded()))%",
                value: $draft.zoom,
                in: 0.3...3.0,
                step: 0.1
            )
            Toggle("Wersja na komputer", isOn: $draft.desktopSite)
            Picker("Odświeżanie", selection: $draft.reloadInterval) {
                Text("Wyłączone").tag(0.0)
                Text("Co 30 s").tag(30.0)
                Text("Co minutę").tag(60.0)
                Text("Co 5 minut").tag(300.0)
                Text("Co 15 minut").tag(900.0)
                Text("Co godzinę").tag(3600.0)
            }
        } header: {
            Text("Wyświetlanie")
        } footer: {
            Text("Ekran zewnętrzny nie obsługuje dotyku – strona wyświetla się bez przewijania. Po błędzie sieci strona ładuje się ponownie po 15 s.")
        }
    }

    private var fitSection: some View {
        Section {
            Picker("Kadrowanie", selection: $draft.fit) {
                ForEach(ContentFit.allCases) { fit in
                    Text(fit.title).tag(fit)
                }
            }
            .pickerStyle(.segmented)
        } header: {
            Text("Kadrowanie")
        } footer: {
            Text(draft.fit == .fill
                 ? "Treść wypełnia całe pole, nadmiar jest przycinany."
                 : "Cała treść jest widoczna, wolne miejsce ma kolor tła.")
        }
    }

    private var placementSection: some View {
        Section {
            PlacementPreview(scene: scene, item: draft)
                .frame(height: 90)
                .frame(maxWidth: .infinity)
            Stepper("Kolumna: \(draft.column + 1)", value: $draft.column, in: 0...(scene.columns - 1))
            Stepper("Wiersz: \(draft.row + 1)", value: $draft.row, in: 0...(scene.rows - 1))
            Stepper("Szerokość: \(draft.columnSpan)", value: $draft.columnSpan, in: 1...scene.columns)
            Stepper("Wysokość: \(draft.rowSpan)", value: $draft.rowSpan, in: 1...scene.rows)
        } header: {
            Text("Położenie na siatce")
        } footer: {
            if let placementProblem {
                Text(placementProblem).foregroundStyle(.red)
            } else {
                Text("Szerokość i wysokość podaje się w polach siatki.")
            }
        }
    }

    // MARK: - Import

    private func importFromPhotos(_ items: [PhotosPickerItem]) async {
        isImporting = true
        defer { isImporting = false }
        var names: [String] = []
        var failures = 0
        for item in items {
            do {
                let name = draft.kind == .video
                    ? try await MediaImporter.importVideo(item)
                    : try await MediaImporter.importImage(item)
                names.append(name)
            } catch {
                failures += 1
            }
        }
        apply(names)
        if failures > 0 {
            importError = "Nie udało się zaimportować \(failures) z \(items.count) plików."
        }
    }

    private func importFromFiles(_ urls: [URL]) async {
        isImporting = true
        defer { isImporting = false }
        do {
            apply(try await MediaImporter.importFiles(urls))
        } catch {
            importError = error.localizedDescription
        }
    }

    private func apply(_ names: [String]) {
        guard !names.isEmpty else { return }
        if draft.kind == .slideshow {
            draft.media.append(contentsOf: names)
        } else if let last = names.last {
            draft.media = [last]
        }
    }
}

private struct MediaPreview: View {
    let fileName: String
    let kind: ItemKind

    var body: some View {
        Group {
            if kind == .video {
                VideoThumbnailView(fileName: fileName, fit: .fit, pixelSize: 800)
            } else {
                StoredImageView(fileName: fileName, fit: .fit, pixelSize: 800)
            }
        }
        .frame(height: 180)
        .frame(maxWidth: .infinity)
        .background(Color.black, in: RoundedRectangle(cornerRadius: 8))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}

/// Miniature grid showing where the edited item lands.
private struct PlacementPreview: View {
    let scene: DisplayScene
    let item: SceneItem

    var body: some View {
        GeometryReader { proxy in
            let layout = GridLayout(scene: scenePreview, size: proxy.size)
            let valid = scene.canPlace(item)
            ZStack(alignment: .topLeading) {
                ForEach(scene.allCells, id: \.self) { cell in
                    let frame = layout.frame(for: cell)
                    RoundedRectangle(cornerRadius: 3)
                        .fill(Color.secondary.opacity(0.12))
                        .frame(width: frame.width, height: frame.height)
                        .offset(x: frame.minX, y: frame.minY)
                }
                ForEach(scene.items.filter { $0.id != item.id }) { other in
                    let frame = layout.frame(for: other)
                    RoundedRectangle(cornerRadius: 3)
                        .fill(Color.secondary.opacity(0.4))
                        .overlay {
                            Image(systemName: other.kind.systemImage)
                                .font(.caption2)
                                .foregroundStyle(.background)
                        }
                        .frame(width: frame.width, height: frame.height)
                        .offset(x: frame.minX, y: frame.minY)
                }
                let frame = layout.frame(for: item)
                RoundedRectangle(cornerRadius: 3)
                    .fill((valid ? Color.accentColor : Color.red).opacity(0.75))
                    .overlay {
                        Image(systemName: item.kind.systemImage)
                            .font(.caption)
                            .foregroundStyle(.white)
                    }
                    .frame(width: max(frame.width, 0), height: max(frame.height, 0))
                    .offset(x: frame.minX, y: frame.minY)
            }
        }
        .aspectRatio(16.0 / 9.0, contentMode: .fit)
    }

    /// Fixed small gap so cells stay distinguishable regardless of scene spacing.
    private var scenePreview: DisplayScene {
        var copy = scene
        copy.spacing = 60
        copy.cornerRadius = 0
        return copy
    }
}
