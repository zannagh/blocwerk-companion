import SwiftUI

/// The attempt bar of a boulder: on a circuit the laps are picked above the three buttons and go with a send or
/// flash. Any other boulder has the buttons only.
struct CircuitAttemptBar: View {
    let grade: String?
    let lapGrades: [String]?
    let log: (AscentType, Int?) -> Void

    @State private var laps = 1

    var body: some View {
        VStack(spacing: BWSpace.m) {
            if LapGrades.isCircuit(lapGrades) {
                LapPicker(laps: $laps, grade: grade, lapGrades: lapGrades)
            }
            AttemptBar { log($0, LapGrades.logged(laps, type: $0, lapGrades: lapGrades)) }
        }
    }
}
