#if DEBUG
import UIKit

/// Debug-only launch arguments used for screenshots and manual testing:
///   -resetData       remove all scenes
///   -seedDemo        create demo scenes when there are none
///   -activateFirst   show the first scene on the external display
///   -openFirstScene  open the editor of the first scene (see SceneListView)
/// A video placed at Documents/demo.mp4 (or .mov) is used for the video cell.
enum DemoSeed {
    @MainActor
    static func applyLaunchArguments(to store: SceneStore) {
        let arguments = ProcessInfo.processInfo.arguments
        if arguments.contains("-resetData") {
            store.activeSceneID = nil
            store.scenes = []
        }
        if arguments.contains("-seedDemo"), store.scenes.isEmpty {
            store.scenes = makeDemoScenes()
        }
        if arguments.contains("-activateFirst") {
            store.activate(store.scenes.first?.id)
        }
    }

    private static func makeDemoScenes() -> [DisplayScene] {
        let palette: [(UIColor, UIColor, String)] = [
            (.systemIndigo, .systemTeal, "Witamy"),
            (.systemOrange, .systemPink, "Slajd 1"),
            (.systemGreen, .systemBlue, "Slajd 2"),
            (.systemPurple, .systemRed, "Slajd 3"),
        ]
        let images = palette.compactMap { gradientImage(from: $0.0, to: $0.1, title: $0.2) }

        var mixed = DisplayScene(name: "Demo – siatka 3×2", rows: 2, columns: 3, spacing: 24, cornerRadius: 24)
        mixed.background = RGBAColor(red: 0.08, green: 0.09, blue: 0.12, alpha: 1)

        var web = SceneItem(kind: .web, row: 0, column: 0, rowSpan: 1, columnSpan: 2)
        web.url = URL(string: "https://www.apple.com")
        mixed.items.append(web)

        if let first = images.first {
            var image = SceneItem(kind: .image, row: 0, column: 2)
            image.media = [first]
            mixed.items.append(image)
        }

        var slideshow = SceneItem(kind: .slideshow, row: 1, column: 0)
        slideshow.media = Array(images.dropFirst())
        slideshow.interval = 3
        mixed.items.append(slideshow)

        if let video = demoVideo() {
            var item = SceneItem(kind: .video, row: 1, column: 1)
            item.media = [video]
            mixed.items.append(item)
        }

        var fullWeb = DisplayScene(name: "Strona na cały ekran", rows: 1, columns: 1)
        var page = SceneItem(kind: .web, row: 0, column: 0)
        page.url = URL(string: "https://example.com")
        page.zoom = 2
        fullWeb.items = [page]

        return [mixed, fullWeb]
    }

    private static func demoVideo() -> String? {
        let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        for name in ["demo.mp4", "demo.mov"] {
            let url = documents.appendingPathComponent(name)
            if FileManager.default.fileExists(atPath: url.path) {
                return try? MediaLibrary.store(copying: url)
            }
        }
        return nil
    }

    private static func gradientImage(from start: UIColor, to end: UIColor, title: String) -> String? {
        let size = CGSize(width: 1600, height: 900)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let image = UIGraphicsImageRenderer(size: size, format: format).image { context in
            let colors = [start.cgColor, end.cgColor] as CFArray
            if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 1]) {
                context.cgContext.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: size.width, y: size.height), options: [])
            }
            let attributes: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 180, weight: .heavy),
                .foregroundColor: UIColor.white.withAlphaComponent(0.9),
            ]
            let text = title as NSString
            let textSize = text.size(withAttributes: attributes)
            text.draw(at: CGPoint(x: (size.width - textSize.width) / 2, y: (size.height - textSize.height) / 2), withAttributes: attributes)
        }
        guard let data = image.jpegData(compressionQuality: 0.85) else { return nil }
        return try? MediaLibrary.store(data: data, fileExtension: "jpg")
    }
}
#endif
