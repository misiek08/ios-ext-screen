import CoreTransferable
import PhotosUI
import SwiftUI
import UniformTypeIdentifiers

/// A video received from the Photos picker, copied straight into the media
/// library (videos are too large to load as `Data`).
struct ImportedMovie: Transferable {
    let fileName: String

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(importedContentType: .movie) { received in
            ImportedMovie(fileName: try MediaLibrary.store(copying: received.file))
        }
    }
}

enum MediaImportError: LocalizedError {
    case unreadable

    var errorDescription: String? {
        "Nie udało się odczytać wybranego pliku."
    }
}

enum MediaImporter {
    static func importImage(_ item: PhotosPickerItem) async throws -> String {
        guard let data = try await item.loadTransferable(type: Data.self) else {
            throw MediaImportError.unreadable
        }
        let type = item.supportedContentTypes.first { $0.conforms(to: .image) }
        return try MediaLibrary.store(data: data, fileExtension: type?.preferredFilenameExtension ?? "jpg")
    }

    static func importVideo(_ item: PhotosPickerItem) async throws -> String {
        guard let movie = try await item.loadTransferable(type: ImportedMovie.self) else {
            throw MediaImportError.unreadable
        }
        return movie.fileName
    }

    /// Copies files picked in the Files app (security-scoped URLs).
    static func importFiles(_ urls: [URL]) async throws -> [String] {
        try await Task.detached(priority: .userInitiated) {
            try urls.map { url in
                let hasAccess = url.startAccessingSecurityScopedResource()
                defer { if hasAccess { url.stopAccessingSecurityScopedResource() } }
                return try MediaLibrary.store(copying: url)
            }
        }.value
    }
}
