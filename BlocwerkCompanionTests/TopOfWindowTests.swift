import SwiftUI
import Testing
import UIKit
@testable import Blocwerk

/// What `TopOfWindow` shows lies over what the page draws later, stands where it is written, and goes with it.
@MainActor
struct TopOfWindowTests {
    /// Like the wall's photo: in a card, whose border is drawn over its content, with a square hanging out at the top.
    private struct Page: View {
        let onTop: Bool
        let shows: Bool
        var gone: () -> Void = {}

        var body: some View {
            Color.green
                .frame(width: 200, height: 100)
                .overlay {
                    if shows, onTop {
                        TopOfWindow { square }
                    } else if shows {
                        square
                    }
                }
                .padding(20)
                .overlay { Rectangle().strokeBorder(.blue, lineWidth: 6) }
                .overlay(alignment: .top) { Color.blue.frame(width: 60, height: 60) }
        }

        private var square: some View {
            Color.red.frame(width: 40, height: 80).position(x: 100, y: 0).onDisappear(perform: gone)
        }
    }

    private func window(_ page: Page) throws -> (UIWindow, UIHostingController<Page>) {
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.frame = CGRect(x: 0, y: 0, width: 300, height: 400)
        let host = UIHostingController(rootView: page)
        host.safeAreaRegions = []
        window.rootViewController = host
        window.isHidden = false
        return (window, host)
    }

    /// The colour at a point of the window, as red, green and blue.
    private func colour(_ window: UIWindow, at point: CGPoint) -> [UInt8] {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let image = UIGraphicsImageRenderer(size: CGSize(width: 1, height: 1), format: format).image { _ in
            window.drawHierarchy(
                in: CGRect(origin: CGPoint(x: -point.x, y: -point.y), size: window.bounds.size), afterScreenUpdates: true)
        }
        var rgba = [UInt8](repeating: 0, count: 4)
        let context = CGContext(
            data: &rgba, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4, space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        if let cg = image.cgImage {
            context?.draw(cg, in: CGRect(x: 0, y: 0, width: 1, height: 1))
        }
        return Array(rgba.prefix(3))
    }

    private func isRed(_ colour: [UInt8]) -> Bool {
        colour[0] > 180 && colour[2] < 120
    }

    private func settle() async throws {
        try await Task.sleep(for: .milliseconds(300))
    }

    /// The page is 240 × 140 in the middle of the window, so its border is at y 130 and the photo starts at y 150.
    @Test func liesOverTheBorderWhereItIsWritten() async throws {
        let border = CGPoint(x: 150, y: 133), above = CGPoint(x: 150, y: 115), beside = CGPoint(x: 175, y: 133)
        let (plain, _) = try window(Page(onTop: false, shows: true))
        try await settle()
        #expect(!isRed(colour(plain, at: border)), "without it the border is on top, or this test shows nothing")
        plain.isHidden = true
        let (window, _) = try window(Page(onTop: true, shows: true))
        try await settle()
        #expect(isRed(colour(window, at: border)))
        #expect(isRed(colour(window, at: above)))
        #expect(!isRed(colour(window, at: beside)))
        window.isHidden = true
    }

    /// A page that moves tells its views nothing; the content goes along all the same.
    @Test func followsAMovingPage() async throws {
        let (window, host) = try window(Page(onTop: true, shows: true))
        try await settle()
        host.view.frame.origin.y += 100
        try await settle()
        #expect(isRed(colour(window, at: CGPoint(x: 150, y: 233))))
        #expect(!isRed(colour(window, at: CGPoint(x: 150, y: 133))))
        window.isHidden = true
    }

    @Test func isTheWindowsLastViewWithoutTouchesAndGoesWithThePage() async throws {
        var gone = 0
        let (window, host) = try window(Page(onTop: true, shows: false) { gone += 1 })
        try await settle()
        let before = window.subviews.count
        host.rootView = Page(onTop: true, shows: true) { gone += 1 }
        try await settle()
        #expect(window.subviews.count == before + 1)
        let top = try #require(window.subviews.last)
        #expect(top.frame == window.bounds && !top.isUserInteractionEnabled)
        #expect(window.hitTest(CGPoint(x: 150, y: 133), with: nil)?.isDescendant(of: top) != true)
        host.rootView = Page(onTop: true, shows: false) { gone += 1 }
        try await settle()
        #expect(window.subviews.count == before)
        // The 3D magnifier lets its scene go when it disappears.
        #expect(gone == 1)
        window.isHidden = true
    }
}
