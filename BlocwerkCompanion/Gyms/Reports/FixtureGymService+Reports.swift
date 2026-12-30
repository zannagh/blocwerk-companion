import Foundation

/// The sample gym's reports while the app runs.
actor FixtureGymReports {
    static let shared = FixtureGymReports()

    private var all = [
        FixtureGymReports.sample(1, "Comment", "Offensive", text: "Whoever set this should stop setting.",
            note: "Please have a look."),
        FixtureGymReports.sample(2, "Boulder", "Spam", target: FixtureGymService.now[0].id, text: "Yellow"),
        FixtureGymReports.sample(3, "BetaVideo", "PrivateData", note: "My face is in it, and I did not agree to that."),
        FixtureGymReports.sample(4, "Comment", "Other", status: "Removed"),
    ]

    func listed(openOnly: Bool) -> [GymReport] {
        openOnly ? all.filter(\.isOpen) : all
    }

    func close(_ id: UUID, as status: String) {
        all = all.map { report in
            guard report.id == id else {
                return report
            }
            return GymReport(
                id: id, sectionName: report.sectionName, kind: report.kind, targetId: report.targetId, reason: report.reason,
                note: report.note, text: nil, status: status, createdAt: report.createdAt)
        }
    }

    private static func sample(
        _ number: Int, _ kind: String, _ reason: String, target: UUID = UUID(), text: String? = nil, note: String? = nil,
        status: String = "Open"
    ) -> GymReport {
        GymReport(
            id: UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000d20\(number)")!, sectionName: "Slab left of the entrance",
            kind: kind, targetId: target, reason: reason, note: note, text: text, status: status,
            createdAt: .now.addingTimeInterval(Double(-number) * 30_000))
    }
}

extension FixtureGymService {
    func reports(of gymId: UUID, openOnly: Bool) async throws -> [GymReport]? {
        await FixtureGymReports.shared.listed(openOnly: openOnly)
    }

    func keep(report id: UUID, in gymId: UUID) async throws {
        await FixtureGymReports.shared.close(id, as: "Dismissed")
    }

    func remove(report id: UUID, in gymId: UUID) async throws {
        await FixtureGymReports.shared.close(id, as: "Removed")
    }
}
