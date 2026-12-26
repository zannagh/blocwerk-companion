import Foundation
import Observation

/// "Choose your home": the reader's walls, then public ones and gyms, and the save of the one tapped.
@MainActor
@Observable
final class ChooseHomeModel {
    private(set) var mine = Mine.loading
    /// Public walls the reader is not on, of the pages read so far.
    private(set) var others: [PublicWall] = []
    private(set) var nextPage: Int?
    private(set) var publicFailed = false
    /// The gyms by name, of the pages read so far; none where the instance lets only a wall be home.
    private(set) var gyms: [Gym] = []
    private(set) var nextGyms: Int?
    private(set) var gymsFailed = false
    /// The bar did not know the home, and it could not be read either.
    private(set) var couldNotRead = false
    private(set) var isSaving = false
    private(set) var saveError: String?
    /// Counts what was saved, for the sheet that closes with it.
    private(set) var saves = 0
    private let service: any ProfileService
    private let publicWalls: PublicWallsAPI?
    private let access: AccessRequestAPI?
    private let gymService: (any GymService)?
    private var isReadingPage = false
    private var isReadingGyms = false
    /// The newest load; what an older one still reads is dropped.
    private var turn = 0
    private var asksGyms = false

    init(
        service: any ProfileService, publicWalls: PublicWallsAPI?, access: AccessRequestAPI? = nil,
        gyms: (any GymService)? = nil
    ) {
        self.service = service
        gymService = gyms
        self.publicWalls = publicWalls
        self.access = access
    }

    /// The place to open instead of asking, when there is a home. Reads it first while the bar does not know it, so
    /// "not read" is never taken for "none".
    func start(_ bar: TabBarState) async -> HomePlace? {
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
                bar.apply(
                    home: .some(read.profile.homeWallId), gym: read.profile.homeGym.id, standing: read.standing, session: nil)
                bar.takesHomeGym = read.profile.homeGym != .unsupported
            }
        }
        if let place = bar.homePlace {
            return place
        }
        await load(withGyms: bar.takesHomeGym)
        return nil
    }

    /// "Try again" asks for what was asked for before.
    func load(withGyms wanted: Bool? = nil) async {
        asksGyms = wanted ?? asksGyms
        turn += 1
        let asked = turn
        (isReadingGyms, isReadingPage) = (false, false)
        mine = .loading
        (others, nextPage, publicFailed) = ([], nil, false)
        (gyms, nextGyms, gymsFailed) = ([], nil, false)
        do {
            let walls = try await service.walls()
            guard asked == turn else {
                return
            }
            // The reader's own walls show at once; the public ones come in when they answer.
            mine = .loaded(walls)
            async let gyms: Void = asksGyms ? readGyms(0) : ()
            await readPage(0, without: walls)
            await gyms
        } catch {
            if !Task.isCancelled, asked == turn {
                mine = .failed
            }
        }
    }

    /// "More gyms", also after a page that failed.
    func loadMoreGyms() async {
        if let nextGyms {
            await readGyms(nextGyms)
        }
    }

    private func readGyms(_ wanted: Int) async {
        guard let gymService, !isReadingGyms else {
            return
        }
        let asked = turn
        isReadingGyms = true
        defer {
            if asked == turn {
                isReadingGyms = false
            }
        }
        do {
            let page = try await gymService.gyms(page: wanted)
            guard asked == turn else {
                return
            }
            gyms += page?.gyms ?? []
            (nextGyms, gymsFailed) = (page?.nextPage, false)
        } catch {
            guard asked == turn else {
                return
            }
            (nextGyms, gymsFailed) = (wanted, !Task.isCancelled)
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
        let asked = turn
        isReadingPage = true
        defer {
            if asked == turn {
                isReadingPage = false
            }
        }
        do {
            let page = try await publicWalls.page(wanted)
            guard asked == turn else {
                return
            }
            let own = Set(walls.map(\.id))
            others += (page?.walls ?? []).filter { !own.contains($0.id) }
            nextPage = page?.nextPage
            publicFailed = false
        } catch {
            guard asked == turn else {
                return
            }
            publicFailed = !Task.isCancelled
            nextPage = wanted
        }
    }

    /// Saves the tapped place and tells the bar, which the page watches to open it.
    func choose(_ place: HomePlace, bar: TabBarState) async {
        guard !isSaving else {
            return
        }
        isSaving = true
        saveError = nil
        defer { isSaving = false }
        let era = bar.resets
        do {
            let saved = try await service.update(.home(place, instead: nil))
            if bar.resets == era {
                let own: [MeWall]? = if case .loaded(let walls) = mine { walls } else { nil }
                bar.homeSaved(saved.homeWallId, standing: .choice(saved.homeWallId, own: own), gym: saved.homeGym.id)
            }
            saves += 1
        } catch {
            let kind = if case .gym = place { "gym" } else { "wall" }
            saveError = "Your home \(kind) was not saved. Please try again."
        }
    }
}
