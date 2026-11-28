import Foundation

enum GalleryFormat {
    /// `28 Nov 2026`, in the reader's time zone.
    static func date(_ date: Date) -> String {
        ActivityFormat.formatted(date, "d MMM yyyy")
    }

    /// `28 Nov 2026, 14:05`, in the reader's time zone.
    static func dateTime(_ date: Date) -> String {
        ActivityFormat.formatted(date, "d MMM yyyy, HH:mm")
    }

    /// `unknown size`, `800 kB` or `3.2 MB` (binary units), as the web's lightbox says it.
    static func size(_ bytes: Int64) -> String {
        guard bytes > 0 else {
            return "unknown size"
        }
        if bytes < 1_048_576 {
            return "\(Int((Double(bytes) / 1_024).rounded())) kB"
        }
        return (Double(bytes) / 1_048_576).formatted(.number.precision(.fractionLength(0...1)).locale(Locale(identifier: "en_US"))) + " MB"
    }

    static func countText(_ count: Int) -> String {
        "\(count) image\(count == 1 ? "" : "s")"
    }
}
