import Foundation
import Observation

/// The gyms offered to somebody who is signed out, page by page.
@MainActor
@Observable
final class PublicGymsModel {
    /// The list is not a way to walk an instance, as with the public walls.
    static let maxPages = 10

    private(set) var gyms: [VisitorGym] = []
    private(set) var nextPage: Int?
    private(set) var failed = false
    private(set) var isReading = false

    private let api: VisitorGymAPI
    /// The newest load; a read of an older one changes nothing.
    private var turn = 0

    init(api: VisitorGymAPI) {
        self.api = api
    }

    /// From the first page, dropping a read that runs: that one may belong to a task that was cancelled.
    func load() async {
        turn += 1
        await read(0)
    }

    /// "More gyms", also after a page that failed.
    func more() async {
        if let nextPage, !isReading {
            await read(nextPage)
        }
    }

    private func read(_ page: Int) async {
        let asked = turn
        isReading = true
        defer {
            if asked == turn {
                isReading = false
            }
        }
        do {
            let found = try await api.gyms(page: page)
            guard asked == turn else {
                return
            }
            gyms = (page == 0 ? [] : gyms) + (found?.gyms ?? [])
            nextPage = found?.nextPage.flatMap { $0 > page && $0 < Self.maxPages ? $0 : nil }
            failed = false
        } catch {
            if asked == turn {
                failed = !Task.isCancelled
            }
        }
    }
}
