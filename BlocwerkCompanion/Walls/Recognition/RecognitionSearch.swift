import SwiftUI

/// The frame that goes over the photo while the holds are searched, area by area, there and back in rows: nobody knows
/// where the search really is. What it does not look at lies in shade, and a line runs through it.
struct RecognitionSearch {
    let size: CGSize
    /// Seconds since the view began.
    let now: Double
    /// When the search was over.
    let foundAt: Double?

    static let (columns, rows) = (4, 3)
    /// Seconds in one area.
    static let dwell = 0.52
    /// Seconds in which it goes away at the end.
    static let fading = 0.3

    static func isOver(foundAt: Double?, now: Double) -> Bool {
        foundAt.map { now - $0 >= fading } ?? false
    }

    static func area(_ number: Int, in size: CGSize) -> CGRect {
        let place = number % (columns * rows)
        let row = place / columns
        let column = row.isMultiple(of: 2) ? place % columns : columns - 1 - place % columns
        let (width, height) = (size.width / Double(columns), size.height / Double(rows))
        return CGRect(x: Double(column) * width, y: Double(row) * height, width: width, height: height)
    }

    func draw(_ context: GraphicsContext) {
        guard !Self.isOver(foundAt: foundAt, now: now) else {
            return
        }
        var context = context
        context.opacity = foundAt.map { 1 - (now - $0) / Self.fading } ?? 1
        let share = now.truncatingRemainder(dividingBy: Self.dwell) / Self.dwell
        let area = area(share)
        var shade = Path(CGRect(origin: .zero, size: size))
        shade.addRect(area)
        context.fill(shade, with: .color(RecognitionInk.dark.opacity(0.4)), style: FillStyle(eoFill: true))
        let frame = area.insetBy(dx: 4, dy: 4)
        if foundAt == nil {
            line(context, in: frame, share: share)
        }
        let corners = RecognitionInk.corners(frame, length: 17)
        RecognitionInk.cased(context, corners, width: 3, color: RecognitionInk.lead.color, edge: 0.6, scale: 1)
    }

    private func area(_ share: Double) -> CGRect {
        let number = Int(now / Self.dwell)
        let (from, to) = (Self.area(max(number - 1, 0), in: size), Self.area(number, in: size))
        let way = RecognitionPainter.easeInOut(min(share / 0.45, 1))
        return CGRect(
            x: from.minX + (to.minX - from.minX) * way, y: from.minY + (to.minY - from.minY) * way, width: to.width,
            height: to.height)
    }

    private func line(_ context: GraphicsContext, in frame: CGRect, share: Double) {
        let x = frame.minX + frame.width * share
        let tail = min(54, x - frame.minX)
        let lead = RecognitionInk.lead.color
        context.fill(
            Path(CGRect(x: x - tail, y: frame.minY, width: tail, height: frame.height)),
            with: .linearGradient(
                Gradient(colors: [lead.opacity(0), lead.opacity(0.36)]), startPoint: CGPoint(x: x - tail, y: 0),
                endPoint: CGPoint(x: x, y: 0)))
        context.fill(Path(CGRect(x: x, y: frame.minY, width: 1.5, height: frame.height)), with: .color(.white))
    }
}
