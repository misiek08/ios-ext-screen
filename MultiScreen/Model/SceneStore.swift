import Foundation
import Observation
import SwiftUI

/// Single source of truth for all scenes and the scene currently shown on the
/// external display. Shared between the phone UI and the external display
/// window, so edits are visible on the big screen immediately.
@MainActor
@Observable
final class SceneStore {
    static let shared = SceneStore()

    var scenes: [DisplayScene] = [] {
        didSet { save() }
    }

    var activeSceneID: UUID? {
        didSet { save() }
    }

    @ObservationIgnored private var isLoading = false
    @ObservationIgnored private let fileURL: URL

    init(fileURL: URL = Storage.scenesFile) {
        self.fileURL = fileURL
        load()
        MediaLibrary.removeUnreferenced(keeping: referencedMedia)
    }

    var activeScene: DisplayScene? {
        guard let activeSceneID else { return nil }
        return scene(id: activeSceneID)
    }

    func scene(id: UUID) -> DisplayScene? {
        scenes.first { $0.id == id }
    }

    func binding(for id: UUID) -> Binding<DisplayScene>? {
        guard let initial = scene(id: id) else { return nil }
        return Binding(
            get: { [weak self] in self?.scene(id: id) ?? initial },
            set: { [weak self] in self?.update($0) }
        )
    }

    // MARK: - Mutations

    @discardableResult
    func addScene() -> DisplayScene {
        let scene = DisplayScene(name: nextSceneName())
        scenes.append(scene)
        return scene
    }

    func update(_ scene: DisplayScene) {
        guard let index = scenes.firstIndex(where: { $0.id == scene.id }) else { return }
        if scenes[index] != scene {
            scenes[index] = scene
        }
    }

    @discardableResult
    func duplicate(_ id: UUID) -> DisplayScene? {
        guard let index = scenes.firstIndex(where: { $0.id == id }) else { return nil }
        var copy = scenes[index]
        copy.id = UUID()
        copy.name = scenes[index].name + " (kopia)"
        copy.items = copy.items.map { item in
            var item = item
            item.id = UUID()
            return item
        }
        scenes.insert(copy, at: index + 1)
        return copy
    }

    func delete(_ id: UUID) {
        if activeSceneID == id { activeSceneID = nil }
        scenes.removeAll { $0.id == id }
    }

    func move(fromOffsets source: IndexSet, toOffset destination: Int) {
        scenes.move(fromOffsets: source, toOffset: destination)
    }

    /// Shows the scene on the external display (`nil` clears the display).
    func activate(_ id: UUID?) {
        activeSceneID = id
    }

    var referencedMedia: Set<String> {
        scenes.reduce(into: Set<String>()) { $0.formUnion($1.referencedMedia) }
    }

    // MARK: - Persistence

    private struct Snapshot: Codable {
        var scenes: [DisplayScene]
        var activeSceneID: UUID?
    }

    private func nextSceneName() -> String {
        let names = Set(scenes.map(\.name))
        var number = scenes.count + 1
        while names.contains("Scena \(number)") { number += 1 }
        return "Scena \(number)"
    }

    private func load() {
        isLoading = true
        defer { isLoading = false }
        guard let data = try? Data(contentsOf: fileURL),
              let snapshot = try? JSONDecoder().decode(Snapshot.self, from: data) else { return }
        scenes = snapshot.scenes
        activeSceneID = snapshot.activeSceneID.flatMap { id in snapshot.scenes.contains { $0.id == id } ? id : nil }
    }

    private func save() {
        guard !isLoading else { return }
        let snapshot = Snapshot(scenes: scenes, activeSceneID: activeSceneID)
        do {
            let data = try JSONEncoder().encode(snapshot)
            try data.write(to: fileURL, options: .atomic)
        } catch {
            print("SceneStore: save failed: \(error)")
        }
    }
}
