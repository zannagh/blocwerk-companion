import SwiftUI

/// Three dots for the three taps.
struct WallBoxProgress: View {
    let step: WallBoxStep

    private var done: Int {
        switch step {
        case .floorStart: 0
        case .floorEnd: 1
        case .top: 2
        case .done: 3
        }
    }

    var body: some View {
        HStack(spacing: BWSpace.m) {
            ForEach(0..<3) { index in
                Capsule()
                    .fill(index < done ? Color.bwAccent : Color.bwBorder)
                    .frame(width: 28, height: 5)
            }
        }
        .accessibilityLabel("Wall box: \(done) of 3 points")
    }
}
