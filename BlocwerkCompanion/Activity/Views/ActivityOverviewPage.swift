import SwiftUI

/// The first page: title with the add menu, the session, the grid, the day card, progression and recent activities.
struct ActivityOverviewPage: View {
    let model: ActivityViewModel
    let content: ActivityContent
    let showAll: () -> Void

    @State private var showsWallPicker = false
    @State private var showsLogByGrade = false
    /// "Log a past session" was tapped: its sheet opens once the one it is on has closed.
    @State private var wantsPastSession = false
    @State private var showsPastSession = false
    /// A past session's sheet was closed, by its buttons.
    @State private var past: PastSessionModel?
    @Environment(\.openSession) private var openSession
    @Environment(\.endSession) private var endSession
    @Environment(\.openActivity) private var openActivity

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
        .sheet(isPresented: $showsLogByGrade, onDismiss: {
            showsPastSession = wantsPastSession
            wantsPastSession = false
        }) {
            LogByGradeSheet(model: model) { wantsPastSession = true }
        }
        .sheet(isPresented: $showsPastSession, onDismiss: finishPast) {
            PastSessionSheet(service: model.service) { closed in
                past = closed
                showsPastSession = false
            }
        }
    }

    /// Only after the sheet has gone: "Save to Health" may ask for the attempts in a sheet of its own.
    private func finishPast() {
        guard let closed = past else {
            // Swiped away: an answer lost before that may hide a session that was added.
            Task { await model.load() }
            return
        }
        past = nil
        if let activity = closed.added?.activity {
            openActivity?(activity.id)
        }
        Task { await model.finished(closed) }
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
