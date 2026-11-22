import Foundation

enum Storage {
    static let root: URL = {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let url = base.appendingPathComponent("MultiScreen", isDirectory: true)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }()

    static let scenesFile = root.appendingPathComponent("scenes.json")

    static let mediaDirectory: URL = {
        let url = root.appendingPathComponent("Media", isDirectory: true)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }()
}

/// Imported photos and videos live as plain files in Application Support.
/// Scenes reference them by file name.
enum MediaLibrary {
    static func url(for fileName: String) -> URL {
        Storage.mediaDirectory.appendingPathComponent(fileName, isDirectory: false)
    }

    static func exists(_ fileName: String) -> Bool {
        FileManager.default.fileExists(atPath: url(for: fileName).path)
    }

    /// Saves raw data and returns the new file name.
    static func store(data: Data, fileExtension: String) throws -> String {
        let name = newFileName(fileExtension: fileExtension)
        try data.write(to: url(for: name), options: .atomic)
        return name
    }

    /// Copies a file into the library and returns the new file name.
    static func store(copying source: URL) throws -> String {
        let name = newFileName(fileExtension: source.pathExtension)
        try FileManager.default.copyItem(at: source, to: url(for: name))
        return name
    }

    /// Deletes files that no scene refers to any more.
    static func removeUnreferenced(keeping referenced: Set<String>) {
        let fm = FileManager.default
        guard let files = try? fm.contentsOfDirectory(atPath: Storage.mediaDirectory.path) else { return }
        for file in files where !referenced.contains(file) {
            try? fm.removeItem(at: url(for: file))
        }
    }

    private static func newFileName(fileExtension: String) -> String {
        let ext = fileExtension.isEmpty ? "dat" : fileExtension.lowercased()
        return "\(UUID().uuidString).\(ext)"
    }
}
