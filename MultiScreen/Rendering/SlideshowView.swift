import SwiftUI

/// Cycles through photos with a cross-fade.
struct SlideshowView: View {
    let files: [String]
    let interval: Double
    let shuffle: Bool
    let fit: ContentFit
    let pixelSize: CGFloat

    @State private var index = 0

    var body: some View {
        ZStack {
            if files.isEmpty {
                MissingMediaView()
            } else {
                StoredImageView(fileName: files[index % files.count], fit: fit, pixelSize: pixelSize)
                    .id(index)
                    .transition(.opacity)
            }
        }
        .task(id: files) {
            guard files.count > 1 else { return }
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(max(1, interval)))
                guard !Task.isCancelled else { return }
                let next = nextIndex()
                // Decode the next photo before switching so the fade is smooth.
                _ = await ImageLoader.image(files[next], pixelSize: pixelSize)
                guard !Task.isCancelled else { return }
                withAnimation(.easeInOut(duration: 1.0)) {
                    index = next
                }
            }
        }
    }

    private func nextIndex() -> Int {
        guard shuffle, files.count > 2 else { return (index + 1) % files.count }
        var candidate = index
        while candidate == index {
            candidate = Int.random(in: 0..<files.count)
        }
        return candidate
    }
}
