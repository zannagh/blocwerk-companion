import SwiftUI

/// The first page: title with the add menu, the session, the grid, the day card, progression and recent activities.
struct ActivityOverviewPage: View {
    let model: ActivityViewModel
    let content: ActivityContent
    let showAll: () -> Void

    @State private var showsWallPicker = false
    @State private var showsLogByGrade = false
    @Environment(\.openSession) private var openSession
    @Environment(\.endSession) private var endSession

    var body: some View {
        ScrollViewReader { proxy in
            page
                .task {
                    if let anchor = DebugLaunch.activityAnchor {
                        try? await Task.sleep(for: .milliseconds(400))
                        proxy.scrollTo(anchor, anchor: .top)
                    }
                }
        }
    }

    private var page: some View {
        BWPage {
            BWPageTitle(title: "Activity") {
                ActivityAddMenu(hasSession: content.session != nil, startSession: {
                    showsWallPicker = true
                }, goToSession: goToSession, endSession: {
                    Task {
                        await end()
                    }
                }, logByGrade: model.takesGrades == true ? { showsLogByGrade = true } : nil)
            }
            UnsentTrainingNotice()
            if let session = content.session {
                ActivitySessionNotice(session: session)
            }
            ContributionGridSection(model: model)
            if let card = model.dayCard {
                DaySummaryCard(model: model, card: card)
            }
            ProgressionSection(model: model, content: content, showAll: showAll)
                .id("progression")
            RecentActivitiesSection(activities: Array(content.activities.prefix(6)))
                .id("recent")
        }
        .refreshable { await model.load() }
        .bwToast(Bindable(model).notice)
        .sheet(isPresented: $showsWallPicker) {
            WallPickerSheet(model: model)
        }
        .sheet(isPresented: $showsLogByGrade) {
            LogByGradeSheet(model: model)
        }
    }

    /// Through the bar, which asks how it was; the plain way when the bar does not have this session.
    private func end() async {
        guard let endSession, let shown = content.session else {
            await model.endSession()
            return
        }
        switch await endSession(shown.id) {
        case .notShown:
            await model.endSession()
        case .failed(let message):
            model.notice = message
            await model.load()
        case .ended:
            await model.load()
        }
    }

    /// Opens the session page, when there is a session and tabs to open it in.
    private var goToSession: (() -> Void)? {
        content.session == nil ? nil : openSession
    }
}
