import SwiftUI

/// The Volume Calculator: pick a pyramid, a pyramid by angle, a diamond or a hip roof, enter its size and read off the
/// saw angles and the pieces to cut. Runs on this iPhone, as the web page does in the browser.
struct VolumeCalculatorView: View {
    @State private var model = VolumeCalculatorModel()

    var body: some View {
        BWPage {
            BWBackTitle(title: "Volume Calculator")
            Text("Calculate cutting plans for climbing wall volumes. Enter your dimensions and get exact piece measurements with bevel angles.")
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
            BWNotice(text: "This tool is in active development. Double-check all measurements and angles before cutting wood.", kind: .info)
            if !DebugLaunch.calculates {
                inputs
            }
            if let result = model.result {
                VolumeResultView(result: result, title: model.title, thickness: model.resultThickness)
            }
        }
        .bwTopBar()
        .defaultScrollAnchor(DebugLaunch.scrollsToBottom ? .bottom : nil)
        .task {
            if let mode = DebugLaunch.volumeMode {
                model.mode = mode
            }
            if DebugLaunch.calculates {
                model.calculate()
            }
        }
    }

    private var inputs: some View {
        BWCard {
            Picker("Volume", selection: $model.mode) {
                ForEach(VolumeMode.allCases) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented)
            VolumeInputsView(model: model)
            Button("Calculate") { model.calculate() }
                .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
            if let error = model.error {
                BWNotice(text: error, kind: .danger)
            }
        }
    }
}
