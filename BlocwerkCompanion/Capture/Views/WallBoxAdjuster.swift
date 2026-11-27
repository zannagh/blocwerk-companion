import SwiftUI

/// Height and depth of the box, after the taps.
struct WallBoxAdjuster: View {
    let box: WallBox
    let driver: any CaptureDriving

    var body: some View {
        VStack(spacing: BWSpace.xs) {
            LabeledContent("Width", value: metres(box.width))
            slider(
                "Height", value: box.height, range: WallBoxBuilder.heightRange,
                action: CaptureAction.setWallHeight)
            slider(
                "Reaches out", value: box.front, range: WallBoxBuilder.frontRange,
                action: CaptureAction.setWallFront)
        }
        .bwFont(.secondary)
        .tint(.bwAccent)
    }

    private func slider(
        _ title: String, value: Float, range: ClosedRange<Float>, action: @escaping (Float) -> CaptureAction
    ) -> some View {
        VStack(spacing: 0) {
            LabeledContent(title, value: metres(value))
            Slider(
                value: Binding(get: { value }, set: { driver.perform(action($0)) }),
                in: range, step: 0.05)
        }
    }

    private func metres(_ value: Float) -> String {
        Measurement(value: Double(value), unit: UnitLength.meters)
            .formatted(.measurement(width: .abbreviated, numberFormatStyle: .number.precision(.fractionLength(2))))
    }
}
