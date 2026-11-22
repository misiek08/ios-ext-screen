import SwiftUI

/// Shows an image from the media library, decoded off the main thread at a
/// size matching the cell.
struct StoredImageView: View {
    let fileName: String?
    let fit: ContentFit
    let pixelSize: CGFloat

    @State private var image: UIImage?
    @State private var failed = false

    init(fileName: String?, fit: ContentFit, pixelSize: CGFloat) {
        self.fileName = fileName
        self.fit = fit
        self.pixelSize = pixelSize
        // Use an already decoded image synchronously so slideshows cross-fade
        // without a black frame.
        _image = State(initialValue: fileName.flatMap { ImageLoader.cachedImage($0, pixelSize: pixelSize) })
    }

    var body: some View {
        FittedImage(image: image, fit: fit)
            .overlay {
                if fileName == nil || failed { MissingMediaView() }
            }
            .task(id: LoadKey(fileName: fileName, bucket: ImageLoader.bucket(for: pixelSize))) {
                guard let fileName else { return }
                let loaded = await ImageLoader.image(fileName, pixelSize: pixelSize)
                image = loaded
                failed = loaded == nil
            }
    }

    private struct LoadKey: Equatable {
        let fileName: String?
        let bucket: Int
    }
}

/// First frame of a video from the media library.
struct VideoThumbnailView: View {
    let fileName: String?
    let fit: ContentFit
    let pixelSize: CGFloat

    @State private var image: UIImage?

    var body: some View {
        FittedImage(image: image, fit: fit)
            .overlay {
                if fileName == nil { MissingMediaView() }
            }
            .task(id: fileName) {
                guard let fileName else { return }
                image = await ImageLoader.videoThumbnail(fileName, pixelSize: pixelSize)
            }
    }
}

/// Image that fills or fits the proposed frame without changing layout size.
struct FittedImage: View {
    let image: UIImage?
    let fit: ContentFit

    var body: some View {
        Color.clear
            .overlay {
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .aspectRatio(contentMode: fit.contentMode)
                }
            }
            .clipped()
    }
}
