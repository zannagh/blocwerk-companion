import SwiftUI

/// Marking the wall: three taps, then height and depth, then record.
struct WallBoxPanel: View {
    let driver: any CaptureDriving

    private var builder: WallBoxBuilder {
        driver.wallBox
    }

    var body: some View {
        VStack(spacing: BWSpace.xl) {
            WallBoxProgress(step: builder.step)
            Text(builder.step.prompt)
                .bwFont(.sectionTitle)
                .foregroundStyle(.bwTextHeading)
                .multilineTextAlignment(.center)
            if let problem = builder.problem {
                BWNotice(text: problem)
            }
            if let box = builder.box {
                WallBoxAdjuster(box: box, driver: driver)
            }
            HStack(spacing: BWSpace.xl) {
                if builder.step != .floorStart {
                    Button("Mark again", systemImage: "arrow.counterclockwise") {
                        driver.perform(.resetWallBox)
                    }
                    .buttonStyle(.bwSecondary)
                }
                if driver.step == .markWall {
                    Button("Record", systemImage: "record.circle") {
                        driver.perform(.record)
                    }
                    .buttonStyle(.bwPrimary)
                    .disabled(!driver.canRecord)
                }
            }
            if driver.step == .markWall, builder.box != nil {
                Text("Exposure, white balance and focus lock when recording starts: aim at the wall.")
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
                    .multilineTextAlignment(.center)
            }
        }
    }
}
