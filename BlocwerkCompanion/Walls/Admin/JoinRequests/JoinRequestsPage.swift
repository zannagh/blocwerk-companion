import SwiftUI

/// Who asked to join the wall, each with the website's four decisions, and who is blocked from asking.
struct JoinRequestsPage: View {
    let model: JoinRequestsModel

    @Environment(InstanceStore.self) private var instances
    @State private var reporting: ReportTarget?

    var body: some View {
        BWPage {
            BWBackTitle(title: "Requests")
            if let message = model.message {
                BWNotice(text: message, kind: .warning)
            }
            if model.readFailed {
                BWNotice(text: "The requests could not be loaded.", kind: .danger)
                Button("Try again") { Task { await model.load(from: service) } }
                    .buttonStyle(.bwSecondary)
            }
            list
            blocked
        }
        .bwTopBar()
        .sheet(item: $reporting) { target in
            ReportSheet(model: ReportModel(target: target) { model.hide(target.targetId) })
        }
        .task { await model.load(from: service) }
        .refreshable { await model.load(from: service) }
        .onChange(of: model.message) { _, message in
            if let message {
                AccessibilityNotification.Announcement(message).post()
            }
        }
    }

    @ViewBuilder
    private var list: some View {
        if let requests = model.requests, !requests.isEmpty {
            Text("Names are not checked. Make sure you know the person.")
                .bwFont(.secondary)
                .foregroundStyle(.bwTextSecondary)
            VStack(spacing: BWSpace.m) {
                ForEach(requests) { request in
                    JoinRequestRow(request: request, isWorking: model.working == request.id, canUnblock: model.canUnblock) { decision in
                        Task { await model.decide(request, decision, with: service) }
                    } report: {
                        reporting = ReportTarget(kind: .accessRequest, targetId: request.id, wallId: model.wallId)
                    }
                    .disabled(model.working != nil)
                }
            }
        } else if !model.readFailed {
            BWEmptyState(title: "Nobody is waiting", message: "New requests to join this wall show up here.")
        }
    }

    @ViewBuilder
    private var blocked: some View {
        if !model.blocked.isEmpty {
            Text("Blocked from asking")
                .bwFont(.sectionTitle)
                .foregroundStyle(.bwTextHeading)
                .accessibilityAddTraits(.isHeader)
            VStack(spacing: BWSpace.m) {
                ForEach(model.blocked) { person in
                    BlockedRequesterRow(person: person) { Task { await model.unblock(person, with: service) } }
                        .disabled(model.working != nil)
                }
            }
        }
    }

    private var service: (any JoinRequestService)? {
        JoinRequestServices.current(instances: instances)
    }
}
