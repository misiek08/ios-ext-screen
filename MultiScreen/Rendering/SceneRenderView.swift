import SwiftUI

/// Converts grid coordinates into frames for a given canvas size.
struct GridLayout {
    let rows: Int
    let columns: Int
    let size: CGSize
    let spacing: CGFloat
    let cornerRadius: CGFloat

    init(scene: DisplayScene, size: CGSize) {
        rows = max(scene.rows, 1)
        columns = max(scene.columns, 1)
        self.size = size
        let scale = size.width / DisplayScene.referenceWidth
        spacing = CGFloat(scene.spacing) * scale
        cornerRadius = CGFloat(scene.cornerRadius) * scale
    }

    var cellSize: CGSize {
        CGSize(
            width: max(0, (size.width - spacing * CGFloat(columns + 1)) / CGFloat(columns)),
            height: max(0, (size.height - spacing * CGFloat(rows + 1)) / CGFloat(rows))
        )
    }

    func frame(row: Int, column: Int, rowSpan: Int = 1, columnSpan: Int = 1) -> CGRect {
        let cell = cellSize
        return CGRect(
            x: spacing + CGFloat(column) * (cell.width + spacing),
            y: spacing + CGFloat(row) * (cell.height + spacing),
            width: CGFloat(columnSpan) * cell.width + CGFloat(columnSpan - 1) * spacing,
            height: CGFloat(rowSpan) * cell.height + CGFloat(rowSpan - 1) * spacing
        )
    }

    func frame(for item: SceneItem) -> CGRect {
        frame(row: item.row, column: item.column, rowSpan: item.rowSpan, columnSpan: item.columnSpan)
    }

    func frame(for cell: GridCell) -> CGRect {
        frame(row: cell.row, column: cell.column)
    }
}

/// Draws a whole scene. `live == true` plays videos, runs slideshows and loads
/// web pages; `live == false` draws lightweight thumbnails (editor, lists).
struct SceneRenderView: View {
    let scene: DisplayScene
    var live: Bool

    @Environment(\.displayScale) private var displayScale

    var body: some View {
        GeometryReader { proxy in
            let layout = GridLayout(scene: scene, size: proxy.size)
            ZStack(alignment: .topLeading) {
                scene.background.color
                ForEach(scene.items) { item in
                    let frame = layout.frame(for: item)
                    ItemContentView(
                        item: item,
                        live: live,
                        pixelSize: max(frame.width, frame.height) * displayScale,
                        compact: min(frame.width, frame.height) < 60
                    )
                    .id(item)
                    .frame(width: frame.width, height: frame.height)
                    .clipShape(RoundedRectangle(cornerRadius: layout.cornerRadius, style: .continuous))
                    .offset(x: frame.minX, y: frame.minY)
                }
            }
        }
    }
}

/// Renders a single grid item.
struct ItemContentView: View {
    let item: SceneItem
    let live: Bool
    let pixelSize: CGFloat
    /// Tiny cells (list thumbnails) skip badges and labels.
    var compact = false

    var body: some View {
        ZStack {
            Color.black
            content
        }
    }

    @ViewBuilder
    private var content: some View {
        switch item.kind {
        case .image:
            StoredImageView(fileName: item.media.first, fit: item.fit, pixelSize: pixelSize)

        case .video:
            if live, let name = item.media.first {
                VideoPlayerView(url: MediaLibrary.url(for: name), loop: item.loop, muted: item.muted, fit: item.fit)
            } else {
                VideoThumbnailView(fileName: item.media.first, fit: item.fit, pixelSize: pixelSize)
                    .overlay(alignment: .bottomTrailing) {
                        if !compact { Badge(systemImage: "play.fill") }
                    }
            }

        case .slideshow:
            if live {
                SlideshowView(
                    files: item.media,
                    interval: item.interval,
                    shuffle: item.shuffle,
                    fit: item.fit,
                    pixelSize: pixelSize
                )
            } else {
                StoredImageView(fileName: item.media.first, fit: item.fit, pixelSize: pixelSize)
                    .overlay(alignment: .bottomTrailing) {
                        if !compact { Badge(systemImage: "photo.stack", text: "\(item.media.count)") }
                    }
            }

        case .web:
            if live, let url = item.url {
                WebContentView(
                    url: url,
                    zoom: item.zoom,
                    desktopSite: item.desktopSite,
                    reloadInterval: item.reloadInterval
                )
            } else {
                WebPlaceholderView(url: item.url, compact: compact)
            }
        }
    }
}

private struct Badge: View {
    let systemImage: String
    var text: String?

    var body: some View {
        HStack(spacing: 3) {
            Image(systemName: systemImage)
            if let text { Text(text) }
        }
        .font(.caption2.weight(.semibold))
        .foregroundStyle(.white)
        .padding(.horizontal, 5)
        .padding(.vertical, 3)
        .background(.black.opacity(0.55), in: Capsule())
        .padding(4)
        .minimumScaleFactor(0.5)
    }
}

struct WebPlaceholderView: View {
    let url: URL?
    var compact = false

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(red: 0.10, green: 0.20, blue: 0.40), Color(red: 0.05, green: 0.08, blue: 0.18)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            VStack(spacing: 4) {
                Image(systemName: "globe")
                    .font(compact ? .caption : .title2)
                if !compact {
                    Text(url?.host() ?? "Brak adresu")
                        .font(.caption)
                        .lineLimit(1)
                }
            }
            .foregroundStyle(.white.opacity(0.85))
            .padding(4)
            .minimumScaleFactor(0.4)
        }
    }
}

struct MissingMediaView: View {
    var body: some View {
        Image(systemName: "photo.badge.exclamationmark")
            .font(.title2)
            .foregroundStyle(.white.opacity(0.35))
            .minimumScaleFactor(0.4)
    }
}
