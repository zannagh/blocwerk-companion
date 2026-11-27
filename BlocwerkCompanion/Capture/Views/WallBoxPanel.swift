import SwiftUI

/// Marking the wall: three taps, then height and depth, then record.
struct WallBoxPanel: View {
    let driver: any CaptureDriving

    private var builder: WallBoxBuilder {
        driver.wallBox
    }

    var body: some View {
        VStack(spacing: 12) {
            WallBoxProgress(step: builder.step)
            Text(builder.step.prompt)
                .font(.headline)
                .multilineTextAlignment(.center)
            if let problem = builder.problem {
                Text(problem)
                    .font(.callout)
                    .foregroundStyle(.orange)
                    .multilineTextAlignment(.center)
            }
            if let box = builder.box {
                WallBoxAdjuster(box: box, driver: driver)
            }
            HStack(spacing: 12) {
                if builder.step != .floorStart {
                    Button("Mark again", systemImage: "arrow.counterclockwise") {
                        driver.perform(.resetWallBox)
                    }
                    .buttonStyle(.bordered)
                }
                if driver.step == .markWall {
                    Button("Record", systemImage: "record.circle") {
                        driver.perform(.record)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.red)
                    .disabled(!driver.canRecord)
                }
            }
            .controlSize(.large)
            if driver.step == .markWall, builder.box != nil {
                Text("Exposure, white balance and focus lock when recording starts: aim at the wall.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
    }
}
