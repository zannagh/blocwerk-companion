import Foundation

enum GalleryFormat {
    /// `28 Nov 2026`, in the reader's time zone.
    static func date(_ date: Date) -> String {
        ActivityFormat.formatted(date, "d MMM yyyy")
    }

    static func countText(_ count: Int) -> String {
        "\(count) image\(count == 1 ? "" : "s")"
    }
}
