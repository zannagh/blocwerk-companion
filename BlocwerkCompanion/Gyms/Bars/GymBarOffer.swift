import SwiftUI

/// Gives the menus on other people's content below it "Bar from this gym" (`\.barFromGym`), where the reader is one of
/// the gym's admins, and presents its sheet.
struct GymBarOffer: ViewModifier {
    let gymId: UUID
    let service: any GymService
    /// The reader helps run the gym: only then the instance is asked whether they may bar.
    let mayModerate: Bool
    /// Counts the pulls to refresh: a check that failed is made again then, and when the page is opened again.
    let reads: Int

    @State private var isAdmin = false
    @State private var asked: GymBarSubject?

    func body(content: Content) -> some View {
        content
            .task(id: [mayModerate ? 1 : 0, reads]) {
                if mayModerate, !isAdmin {
                    isAdmin = await Self.mayBar(in: gymId, service)
                }
            }
            .sheet(item: $asked) { GymBarSheet(subject: $0, gymId: gymId, service: service) }
            .environment(\.barFromGym, mayModerate && isAdmin ? { asked = $0 } : nil)
    }

    /// The list of who is barred is answered to the gym's admins alone, and only by an instance with bars.
    static func mayBar(in gymId: UUID, _ service: any GymService) async -> Bool {
        let bars = try? await service.bars(of: gymId)
        return bars != nil
    }
}

extension EnvironmentValues {
    /// Asks whether to bar whoever left this; nil where the reader may not.
    @Entry var barFromGym: ((GymBarSubject) -> Void)?
}
