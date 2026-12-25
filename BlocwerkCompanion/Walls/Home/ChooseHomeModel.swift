import Foundation
import Observation

/// "Choose your home wall": the reader's walls, then public ones, and the save of the one tapped.
@MainActor
@Observable
final class ChooseHomeModel {
    private(set) var mine = Mine.loading
    /// Public walls the reader is not on, of the pages read so far.
    private(set) var others: [PublicWall] = []
    private(set) var nextPage: Int?
    private(set) var publicFailed = false
    /// The bar did not know the home wall, and it could not be read either.
    private(set) var couldNotRead = false
    private(set) var isSaving = false
    private(set) var saveError: String?
    private let service: any ProfileService
    private let publicWalls: PublicWallsAPI?
    private let access: AccessRequestAPI?
    private var isReadingPage = false

    init(service: any ProfileService, publicWalls: PublicWallsAPI?, access: AccessRequestAPI? = nil) {
        self.service = service
        self.publicWalls = publicWalls
        self.access = access
    }

    /// The wall to open instead of asking, when there is a home wall. Reads it first while the bar does not know it, so
    /// "not read" is never taken for "none".
    func start(_ bar: TabBarState) async -> UUID? {
        couldNotRead = false
        if bar.home == nil {
            let era = bar.resets
            let read = try? await TabBarState.readHome(from: service, access: access)
            guard bar.resets == era else {
                return nil
            }
            // A read of the bar's or a save may have set it meanwhile: that stands over this answer or failure.
            if bar.home == nil {
                guard let read else {
                    couldNotRead = !Task.isCancelled
                    return nil
                }
                bar.apply(home: .some(read.profile.homeWallId), standing: read.standing, session: nil)
            }
        }
        if let wallId = bar.homeWallId {
            return wallId
        }
        await load()
        return nil
    }

    func load() async {
        mine = .loading
        others = []
        nextPage = nil
        publicFailed = false
        do {
            let walls = try await service.walls()
            // The reader's own walls show at once; the public ones come in when they answer.
            mine = .loaded(walls)
            await readPage(0, without: walls)
        } catch {
            if !Task.isCancelled {
                mine = .failed
            }
        }
    }

    /// "More public walls", also after a page that failed.
    func loadMore() async {
        if case .loaded(let walls) = mine, let nextPage {
            await readPage(nextPage, without: walls)
        }
    }

    private func readPage(_ wanted: Int, without walls: [MeWall]) async {
        // One at a time, so a double tap does not add a page twice.
        guard let publicWalls, !isReadingPage else {
            return
        }
        isReadingPage = true
        defer { isReadingPage = false }
        do {
            let page = try await publicWalls.page(wanted)
            let own = Set(walls.map(\.id))
            others += (page?.walls ?? []).filter { !own.contains($0.id) }
            nextPage = page?.nextPage
            publicFailed = false
        } catch {
            publicFailed = !Task.isCancelled
            nextPage = wanted
        }
    }

    /// Saves the tapped wall and tells the bar, which the page watches to open it.
    func choose(_ wallId: UUID, bar: TabBarState) async {
        guard !isSaving else {
            return
        }
        isSaving = true
        saveError = nil
        defer { isSaving = false }
        let era = bar.resets
        do {
            let saved = try await service.update(ProfilePatch(homeWall: .set(wallId)))
            if bar.resets == era {
                let own: [MeWall]? = if case .loaded(let walls) = mine { walls } else { nil }
                bar.homeSaved(saved.homeWallId, standing: .choice(saved.homeWallId, own: own))
            }
        } catch {
            saveError = "Your home wall was not saved. Please try again."
        }
    }
}
