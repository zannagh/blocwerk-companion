import UIKit

/// A picked photo ready to upload as the new picture: at most 1024 px on the long side, as JPEG (the instance scales it
/// to 512 px; a smaller upload is quicker on a phone connection and a HEIC photo needs converting anyway).
enum AvatarImage {
    static let longSide: CGFloat = 1_024

    static func prepare(_ data: Data) -> Data? {
        guard let image = UIImage(data: data), image.size.width > 0, image.size.height > 0 else {
            return nil
        }
        let scale = min(1, longSide / max(image.size.width, image.size.height))
        let size = CGSize(width: (image.size.width * scale).rounded(), height: (image.size.height * scale).rounded())
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        let scaled = UIGraphicsImageRenderer(size: size, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
        return scaled.jpegData(compressionQuality: 0.85)
    }
}
