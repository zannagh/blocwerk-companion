import SwiftUI

/// The gym's page with its map. A panel comes over it with a tapped section or boulder and with the filter.
struct GymMapPage: View {
    let model: GymMapModel
    let service: any GymService
    let loads: Int
    let isLoggable: Bool

    var body: some View {
        if model.isBeside {
            // The map stands beside it already.
            ScrollView {
                VStack(alignment: .leading, spacing: BWSpace.m) {
                    GymMapPanelHead(model: model, showsGrip: false)
                    content
                }
                .padding(.horizontal, BWSpace.xl)
                .padding(.bottom, BWSpace.xxl)
            }
            .scrollDismissesKeyboard(.interactively)
        } else {
            ZStack(alignment: .bottom) {
                GymMapStage(model: model, turnsPages: true)
                if model.hasCard {
                    GymMapPanel(model: model) { content }
                }
            }
            // In a visitor's sheet no tab bar hides the shadow under the panel.
            .clipped()
        }
    }

    private var content: some View {
        GymMapPanelContent(model: model, service: service, loads: loads, isLoggable: isLoggable)
    }
}
