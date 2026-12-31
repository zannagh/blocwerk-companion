import SwiftUI

/// Gives the editor's card the products of the instance, or the fixtures' few.
struct HoldProductsModifier: ViewModifier {
    let wallId: UUID

    @Environment(InstanceStore.self) private var instances

    func body(content: Content) -> some View {
        content.environment(\.holdProductSource, source)
    }

    private var source: HoldProductSource? {
        if DebugLaunch.usesWallFixtures {
            var sample = HoldProductShelf.sample.source
            sample.wallId = wallId
            return sample
        }
        return instances.client.map { HoldProductSource.instance($0, wallId: wallId) }
    }
}
