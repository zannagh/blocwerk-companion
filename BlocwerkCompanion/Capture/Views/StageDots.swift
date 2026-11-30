import SwiftUI

/// The four stages as short bars: done ones filled, the current one filled to its progress,
/// later ones empty.
struct StageDots: View {
    let status: StageStatus

    var body: some View {
        HStack(spacing: 4) {
            ForEach(ScanStage.allCases, id: \.self) { stage in
                GeometryReader { geometry in
                    Capsule()
                        .fill(Color.bwBorder)
                        .overlay(alignment: .leading) {
                            Capsule()
                                .fill(Color.bwAccent)
                                .frame(width: geometry.size.width * CGFloat(fill(of: stage)))
                        }
                }
                .frame(height: 5)
            }
        }
        .accessibilityLabel("Stage \(status.stage.number) of 4")
    }

    private func fill(of stage: ScanStage) -> Float {
        if status.isComplete || stage < status.stage {
            return 1
        }
        return stage == status.stage ? max(status.progress, 0.04) : 0
    }
}
