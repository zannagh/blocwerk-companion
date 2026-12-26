import CoreGraphics

/// A view of a floor that fingers can move and zoom.
@MainActor
protocol GymMapMovable: AnyObject {
    func pan(by moved: CGSize)
    func zoom(by factor: CGFloat, around p: CGPoint)
}
