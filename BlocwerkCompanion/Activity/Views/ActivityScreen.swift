import SwiftUI

/// The Activity page: the grid, the progression and the recent activities on the first page, every activity on the
/// second. Swiping pages, or "view all" on the Activities card, moves between them.
struct ActivityScreen: View {
    @Environment(\.activityService) private var service
    @State private var model: ActivityViewModel?
    @State private var page = DebugLaunch.activityPage ?? .overview
    @State private var hasLoaded = false

    var body: some View {
        VStack(spacing: 0) {
            if let model {
                content(model)
            } else {
                BWLoadingText()
            }
        }
        .background(.bwBg)
        .task(id: service?.cacheIdentity) {
            guard let service else {
                return
            }
            let model = ActivityViewModel(service: service)
            self.model = model
            await model.load()
            hasLoaded = true
        }
        .onReceive(NotificationCenter.default.publisher(for: .healthTimesChanged)) { _ in
            if hasLoaded, let model {
                Task { await model.load() }
            }
        }
        // Coming back from a training log or an activity: what was saved there shows up.
        .onAppear {
            if hasLoaded, let model {
                Task { await model.load() }
            }
        }
    }

    @ViewBuilder
    private func content(_ model: ActivityViewModel) -> some View {
        switch model.state {
        case .loading:
            BWLoadingText().frame(maxHeight: .infinity, alignment: .top)
        case .failed(let message):
            BWPage {
                BWPageTitle("Activity")
                BWEmptyState(title: "Activity is not available", message: message) {
                    Button("Try again") { Task { await model.load() } }
                        .buttonStyle(BWPrimaryButtonStyle(compact: true))
                }
            }
        case .loaded(let content):
            pages(model, content)
        }
    }

    private func pages(_ model: ActivityViewModel, _ content: ActivityContent) -> some View {
        VStack(spacing: 0) {
            TabView(selection: $page) {
                ActivityOverviewPage(model: model, content: content, showAll: { page = .list })
                    .tag(ActivityPage.overview)
                ActivityListPage(model: model, content: content)
                    .tag(ActivityPage.list)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            BWPageDots(pages: ActivityPage.allCases, selection: $page, title: \.title)
        }
    }
}
