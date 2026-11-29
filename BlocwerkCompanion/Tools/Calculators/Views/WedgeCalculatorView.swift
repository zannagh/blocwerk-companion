import SwiftUI

/// The Angle Change Wedge: set the wall and the resulting face angle, the face size and the wood, and read off the
/// folds, the side view and the pieces to cut. Runs on this iPhone, as the web page does in the browser.
struct WedgeCalculatorView: View {
    @State private var model = WedgeCalculatorModel()

    var body: some View {
        BWPage {
            BWBackTitle(title: "Angle Change Wedge")
            Text("Design a wedge that changes your wall angle to a new face. Set your wall and resulting face angle (steeper or shallower), the face size and the wood thickness.")
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
            BWNotice(text: "This tool is in active development. Double-check all measurements and angles before cutting wood.", kind: .info)
            if !DebugLaunch.calculates {
                inputs
            }
            if let result = model.result {
                WedgeResultView(result: result, wallAngle: model.resultWallAngle, thickness: model.resultThickness)
            }
        }
        .bwTopBar()
        .defaultScrollAnchor(DebugLaunch.scrollsToBottom ? .bottom : nil)
        .task {
            model.usesLowerPortion = DebugLaunch.wedgeLower
            if DebugLaunch.calculates {
                model.calculate()
            }
        }
    }

    private var inputs: some View {
        BWCard {
            CalculatorField(title: "Wall Angle (°)", text: $model.wallAngle)
            CalculatorField(
                title: "Resulting Face Angle (°)", text: $model.targetAngle,
                hint: "Absolute from horizontal. May be steeper or shallower than the wall.")
            CalculatorField(title: "Face Width (mm)", text: $model.faceWidth)
            CalculatorField(title: "Face Height (mm)", text: $model.faceHeight)
            CalculatorField(title: "Wood Thickness (mm)", text: $model.thickness)
            Toggle("Lower portion", isOn: $model.usesLowerPortion)
                .tint(.bwAccent)
                .bwFont(.body)
                .foregroundStyle(.bwText)
            if model.usesLowerPortion {
                CalculatorField(
                    title: "Lower Portion Angle (°)", text: $model.lowerAngle,
                    hint: "Absolute from horizontal (0° = horizontal). Must sit on the opposite side of the wall from the face; its length is worked out.")
            }
            Button("Calculate") { model.calculate() }
                .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
            if let error = model.error {
                BWNotice(text: error, kind: .danger)
            }
        }
    }
}
