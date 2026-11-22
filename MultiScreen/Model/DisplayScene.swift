import SwiftUI
import UIKit

/// Type of content that can be placed in a grid cell.
enum ItemKind: String, Codable, CaseIterable, Identifiable {
    case image
    case video
    case slideshow
    case web

    var id: String { rawValue }

    var title: String {
        switch self {
        case .image: "Zdjęcie"
        case .video: "Wideo"
        case .slideshow: "Seria zdjęć"
        case .web: "Strona WWW"
        }
    }

    var systemImage: String {
        switch self {
        case .image: "photo"
        case .video: "video"
        case .slideshow: "photo.stack"
        case .web: "globe"
        }
    }
}

/// How visual media fills its cell.
enum ContentFit: String, Codable, CaseIterable, Identifiable {
    case fill
    case fit

    var id: String { rawValue }

    var title: String {
        switch self {
        case .fill: "Wypełnij"
        case .fit: "Dopasuj"
        }
    }

    var contentMode: ContentMode {
        self == .fill ? .fill : .fit
    }
}

/// A single piece of content placed on the scene grid.
///
/// Kept as a flat struct (instead of an enum with associated values) so SwiftUI
/// forms can bind directly to every option.
struct SceneItem: Identifiable, Codable, Hashable {
    var id = UUID()
    var kind: ItemKind

    // Placement (zero-based)
    var row: Int
    var column: Int
    var rowSpan = 1
    var columnSpan = 1

    /// File names inside `MediaLibrary`. One for image / video, many for slideshow.
    var media: [String] = []
    var url: URL?

    var fit: ContentFit = .fill

    // Video
    var loop = true
    var muted = true

    // Slideshow
    var interval: Double = 5
    var shuffle = false

    // Web
    var zoom: Double = 1
    var desktopSite = true
    /// Seconds between automatic reloads, 0 = never.
    var reloadInterval: Double = 0

    var isContentValid: Bool {
        switch kind {
        case .image, .video:
            media.count == 1
        case .slideshow:
            !media.isEmpty
        case .web:
            url.map(WebAddress.isSupported) ?? false
        }
    }

    func overlaps(_ other: SceneItem) -> Bool {
        row < other.row + other.rowSpan && other.row < row + rowSpan
            && column < other.column + other.columnSpan && other.column < column + columnSpan
    }

    func covers(row r: Int, column c: Int) -> Bool {
        (row..<(row + rowSpan)).contains(r) && (column..<(column + columnSpan)).contains(c)
    }

    var subtitle: String {
        switch kind {
        case .image, .video:
            fit.title
        case .slideshow:
            "\(media.count) \(Polish.plural(media.count, one: "zdjęcie", few: "zdjęcia", many: "zdjęć")) · co \(Int(interval)) s"
        case .web:
            url?.host() ?? "brak adresu"
        }
    }
}

struct GridCell: Hashable {
    var row: Int
    var column: Int
}

/// sRGB color that can be stored in JSON.
struct RGBAColor: Codable, Hashable {
    var red: Double
    var green: Double
    var blue: Double
    var alpha: Double

    static let black = RGBAColor(red: 0, green: 0, blue: 0, alpha: 1)

    init(red: Double, green: Double, blue: Double, alpha: Double) {
        self.red = red
        self.green = green
        self.blue = blue
        self.alpha = alpha
    }

    init(_ color: Color) {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        UIColor(color).getRed(&r, green: &g, blue: &b, alpha: &a)
        self.init(red: Double(r), green: Double(g), blue: Double(b), alpha: Double(a))
    }

    var color: Color {
        Color(.sRGB, red: red, green: green, blue: blue, opacity: alpha)
    }
}

/// A screen layout: a simple grid with content placed in its cells.
struct DisplayScene: Identifiable, Codable, Hashable {
    static let maxDimension = 6
    /// Spacing and corner radius are expressed in points of a 1920 pt wide
    /// reference screen and scaled to the real output size.
    static let referenceWidth: CGFloat = 1920

    var id = UUID()
    var name: String
    var rows = 2
    var columns = 2
    var spacing: Double = 0
    var cornerRadius: Double = 0
    var background: RGBAColor = .black
    var items: [SceneItem] = []

    func item(at cell: GridCell) -> SceneItem? {
        items.first { $0.covers(row: cell.row, column: cell.column) }
    }

    var allCells: [GridCell] {
        (0..<rows).flatMap { row in (0..<columns).map { GridCell(row: row, column: $0) } }
    }

    var emptyCells: [GridCell] {
        allCells.filter { item(at: $0) == nil }
    }

    /// Whether `item` fits inside the grid without overlapping other items.
    func canPlace(_ item: SceneItem) -> Bool {
        placementProblem(for: item) == nil
    }

    func placementProblem(for item: SceneItem) -> String? {
        if item.row < 0 || item.column < 0 || item.rowSpan < 1 || item.columnSpan < 1
            || item.row + item.rowSpan > rows || item.column + item.columnSpan > columns {
            return "Element wychodzi poza siatkę \(columns)×\(rows)."
        }
        if let other = items.first(where: { $0.id != item.id && $0.overlaps(item) }) {
            return "Element nachodzi na inny element (\(other.kind.title.lowercased()))."
        }
        return nil
    }

    mutating func upsert(_ item: SceneItem) {
        if let index = items.firstIndex(where: { $0.id == item.id }) {
            items[index] = item
        } else {
            items.append(item)
        }
    }

    mutating func removeItem(id: UUID) {
        items.removeAll { $0.id == id }
    }

    /// Changes grid size. Items that start outside the new grid are removed,
    /// spans of the remaining ones are clamped.
    mutating func resize(rows newRows: Int, columns newColumns: Int) {
        rows = min(max(newRows, 1), Self.maxDimension)
        columns = min(max(newColumns, 1), Self.maxDimension)
        items = items.compactMap { item in
            guard item.row < rows, item.column < columns else { return nil }
            var clamped = item
            clamped.rowSpan = min(item.rowSpan, rows - item.row)
            clamped.columnSpan = min(item.columnSpan, columns - item.column)
            return clamped
        }
    }

    var summary: String {
        "Siatka \(columns)×\(rows) · \(items.count) \(Polish.plural(items.count, one: "element", few: "elementy", many: "elementów"))"
    }

    var referencedMedia: Set<String> {
        Set(items.flatMap(\.media))
    }
}

enum WebAddress {
    static func isSupported(_ url: URL) -> Bool {
        guard let scheme = url.scheme?.lowercased(), ["http", "https"].contains(scheme) else { return false }
        return !(url.host() ?? "").isEmpty
    }

    /// Turns user input such as `example.com/page` into a full URL.
    static func normalize(_ text: String) -> URL? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let withScheme = trimmed.contains("://") ? trimmed : "https://" + trimmed
        guard let url = URL(string: withScheme), isSupported(url) else { return nil }
        return url
    }
}

enum Polish {
    /// Polish plural forms: 1 element, 2–4 elementy, 5+ elementów (12–14 too).
    static func plural(_ count: Int, one: String, few: String, many: String) -> String {
        if count == 1 { return one }
        let lastDigit = count % 10
        let lastTwo = count % 100
        if (2...4).contains(lastDigit) && !(12...14).contains(lastTwo) { return few }
        return many
    }
}
