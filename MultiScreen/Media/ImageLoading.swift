import AVFoundation
import ImageIO
import UIKit

/// Memory cache for decoded, downsampled images and video thumbnails.
final class ImageCache: @unchecked Sendable {
    static let shared = ImageCache()

    private let cache = NSCache<NSString, UIImage>()

    private init() {
        cache.totalCostLimit = 400 * 1024 * 1024
    }

    func image(for key: String) -> UIImage? {
        cache.object(forKey: key as NSString)
    }

    func insert(_ image: UIImage, for key: String) {
        let pixels = image.size.width * image.scale * image.size.height * image.scale
        cache.setObject(image, forKey: key as NSString, cost: Int(pixels * 4))
    }
}

enum ImageLoader {
    /// Rounds the requested size up to a few buckets so cached images are reused.
    static func bucket(for pixelSize: CGFloat) -> Int {
        for size in [256, 512, 1024, 2048, 4096] where CGFloat(size) >= pixelSize {
            return size
        }
        return 4096
    }

    static func cachedImage(_ fileName: String, pixelSize: CGFloat) -> UIImage? {
        ImageCache.shared.image(for: key(fileName, bucket(for: pixelSize)))
    }

    static func image(_ fileName: String, pixelSize: CGFloat) async -> UIImage? {
        let bucket = bucket(for: pixelSize)
        let key = key(fileName, bucket)
        if let cached = ImageCache.shared.image(for: key) { return cached }
        let url = MediaLibrary.url(for: fileName)
        let image = await Task.detached(priority: .userInitiated) {
            downsample(url: url, maxPixel: CGFloat(bucket))
        }.value
        if let image { ImageCache.shared.insert(image, for: key) }
        return image
    }

    static func videoThumbnail(_ fileName: String, pixelSize: CGFloat) async -> UIImage? {
        let bucket = min(bucket(for: pixelSize), 1024)
        let key = "video:" + key(fileName, bucket)
        if let cached = ImageCache.shared.image(for: key) { return cached }
        let asset = AVURLAsset(url: MediaLibrary.url(for: fileName))
        let generator = AVAssetImageGenerator(asset: asset)
        generator.appliesPreferredTrackTransform = true
        generator.maximumSize = CGSize(width: bucket, height: bucket)
        for seconds in [1.0, 0.0] {
            if let (cgImage, _) = try? await generator.image(at: CMTime(seconds: seconds, preferredTimescale: 600)) {
                let image = UIImage(cgImage: cgImage)
                ImageCache.shared.insert(image, for: key)
                return image
            }
        }
        return nil
    }

    private static func key(_ fileName: String, _ bucket: Int) -> String {
        "\(fileName)#\(bucket)"
    }

    /// Decodes the image at a reduced size – full camera photos would use
    /// ~50 MB of memory each otherwise.
    private static func downsample(url: URL, maxPixel: CGFloat) -> UIImage? {
        let sourceOptions = [kCGImageSourceShouldCache: false] as CFDictionary
        guard let source = CGImageSourceCreateWithURL(url as CFURL, sourceOptions) else { return nil }
        let options = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixel,
        ] as CFDictionary
        guard let cgImage = CGImageSourceCreateThumbnailAtIndex(source, 0, options) else { return nil }
        return UIImage(cgImage: cgImage)
    }
}
