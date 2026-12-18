import SwiftUI

/// The boulder page's photo: today's wall with the boulder's holds and, for a boulder that needs a look (marked for
/// review, or historic), the "Now" and "Then" pills to see the wall it was set on.
struct BoulderPhotoSection: View {
    let wallId: UUID
    let boulder: BouldersDocumentBoulder
    let holds: BoulderHolds
    let grid: WallPanelGrid
    let start: WallPanel?
    /// `boulder-meta`'s mark; false where the instance did not say.
    let needsReview: Bool
    /// The wall's generation: after a wall update the older state is read again.
    let wallGeneration: Int

    @Environment(\.wallDataSource) private var source
    @State private var model = BoulderGenerationModel()

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.xxl) {
            if offersToggle {
                GenerationToggle(showsThen: $model.showsThen)
            }
            if let original = model.original, model.showsThen {
                BoulderThenNotice(missing: original.missing, total: holds.roles.count)
                PanelViewer(
                    wallId: wallId, grid: original.grid, start: original.start, roles: original.roles,
                    stepsTo: original.panels, allowsFullScreen: true)
                    .id(original)
            } else {
                BoulderOutdatedNote(grid: grid, panels: holds.panels)
                PanelViewer(
                    wallId: wallId, grid: grid, start: start, roles: holds.roles, stepsTo: holds.panels,
                    allowsFullScreen: true)
                    .id(boulder.id)
            }
        }
        .task(id: reads) {
            await model.load(
                wallId: wallId, boulderId: boulder.id, wanted: reads.wanted, drawnNow: holds.panels.count,
                service: service)
        }
    }

    /// A read-only reader (a share link, the demo wall) has no device key, so the reads are not tried.
    private var service: (any GenerationReadService)? {
        guard let source, !source.isReadOnly else {
            return nil
        }
        return GenerationReads.service(for: source)
    }

    private var offersToggle: Bool {
        GenerationToggleRules.offers(
            hasThen: model.original != nil, needsReview: needsReview, isHistoric: boulder.isHistoric,
            showingThen: model.showsThen)
    }

    private var reads: BoulderThenRead {
        BoulderThenRead(
            boulderId: boulder.id,
            wanted: GenerationToggleRules.wantsThen(needsReview: needsReview, isHistoric: boulder.isHistoric),
            wallGeneration: wallGeneration, source: source?.cacheIdentity)
    }
}
