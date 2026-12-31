import CoreGraphics
import Foundation
import Observation
import SwiftUI

/// The piece of the gym's map on a section's page: what of it shows and how it is zoomed. It stays while the page does.
@MainActor
@Observable
final class SectionMapModel: GymMapMovable {
    private(set) var spot: SectionSpot?
    /// A read has come back, with a map, without one or failed.
    private var isAnswered = false
    /// What the map's read knows of the boulders; a visitor's knows nothing.
    private var hung: [UUID: GymMapBoulder] = [:]

    private(set) var viewport = GymMapViewport()
    /// The view as it was last fitted.
    private(set) var home: GymMapViewport?
    private(set) var stage = CGSize.zero
    /// Counts the moves the app makes itself, which are animated.
    private(set) var flights = 0

    let gymId: UUID
    let sectionId: UUID
    private let isArchive: Bool
    private let service: any GymService
    private let bare: BareSections

    init(
        gymId: UUID, sectionId: UUID, isArchive: Bool = false, service: any GymService, bare: BareSections = .shared
    ) {
        self.gymId = gymId
        self.sectionId = sectionId
        self.isArchive = isArchive
        self.service = service
        self.bare = bare
    }

    private var key: String {
        "\(service.cacheIdentity) \(gymId) \(sectionId)"
    }

    /// Read after the section. A failed read says nothing and keeps the picture that is up.
    func load(for section: SectionBoulders?) async {
        guard !isArchive, section?.isClosed == false else {
            return
        }
        do {
            let response = try await service.map(of: gymId)
            if !Task.isCancelled {
                take(response)
                isAnswered = true
                bare.note(key, isBare: spot == nil)
            }
        } catch {
            isAnswered = isAnswered || !Task.isCancelled
        }
    }

    /// Whether the page holds the picture's place while the map is still on its way, so the list under it stays put.
    /// Not for a section already found without a picture.
    func keepsRoom(for section: SectionBoulders) -> Bool {
        !isArchive && !section.isClosed && !isAnswered && !bare.contains(key)
    }

    /// Nil where the page shows no picture.
    func spot(for section: SectionBoulders) -> SectionSpot? {
        isArchive || section.isClosed ? nil : spot
    }

    /// The same floor and section as before keeps a view that was moved.
    private func take(_ response: GymMapResponse?) {
        let found = SectionSpot.find(sectionId, in: response?.map)
        let isSame = found != nil && found?.floor.id == spot?.floor.id
        hung = Dictionary((response?.boulders ?? []).map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        spot = found
        frame(keepsMoved: isSame)
    }

    func resize(_ size: CGSize) {
        guard size != stage, size.width > 0, size.height > 0 else {
            return
        }
        stage = size
        frame(keepsMoved: false)
    }

    private func frame(keepsMoved: Bool) {
        guard stage.width > 0, let spot else {
            return
        }
        let insets = EdgeInsets(top: 8, leading: 8, bottom: 8, trailing: 8)
        let fitted = GymMapViewport.fit(spot.box, in: stage, insets: insets, most: 40)
        if !keepsMoved || viewport == home {
            viewport = fitted
        }
        home = fitted
    }

    /// Whether the button back to the whole section is offered.
    var isAway: Bool {
        guard let home else {
            return false
        }
        return hypot(viewport.x - home.x, viewport.y - home.y) + abs(viewport.scale - home.scale) * 20 > 6
    }

    func showWhole() {
        if let home {
            viewport = home
            flights += 1
        }
    }

    private var floorSize: CGSize {
        CGSize(width: spot?.floor.width ?? 0, height: spot?.floor.height ?? 0)
    }

    func pan(by moved: CGSize) {
        viewport = viewport.panned(by: moved, in: stage, floor: floorSize)
    }

    func zoom(by factor: CGFloat, around p: CGPoint) {
        viewport = viewport.zoomed(by: factor, around: p, least: home?.scale ?? 4, in: stage, floor: floorSize)
    }
}

/// The boulders on the picture.
extension SectionMapModel {
    /// Those of `boulders` with a place inside the section as it is drawn now.
    func dots(of boulders: [SectionBoulder], reader: GradeReader, like: SectionTag? = nil) -> [GymMapDot] {
        guard let spot else {
            return []
        }
        return boulders.compactMap { boulder in
            GymMapDot.hung(
                boulder.id, in: sectionId, at: hung[boulder.id]?.place ?? boulder.place, inside: spot.ring,
                holdColor: boulder.holdColor,
                grade: reader.onDot(grade: boulder.grade, level: boulder.level),
                best: boulder.myBest, isPale: GymMapDot.isPale(for: like, on: boulder.tags))
        }
    }

    /// Those not taken down that the map's read has without a place, and the list too. One the read does not know is
    /// not counted: the two reads can differ.
    func unplaced(in section: SectionBoulders) -> Int {
        section.boulders.count { boulder in
            guard !boulder.isTakenDown, boulder.place == nil, let known = hung[boulder.id] else {
                return false
            }
            return known.place == nil
        }
    }

    /// The whole floor, pale, with this section marked and the dots of `boulders`.
    func picture(of boulders: [SectionBoulder], reader: GradeReader, like: SectionTag? = nil) -> GymMapPicture? {
        guard let spot else {
            return nil
        }
        let floor = spot.floor
        let patches = floor.sections.compactMap { area -> GymMapPatch? in
            area.points.map {
                GymMapPatch(
                    id: area.id, name: area.id == sectionId ? "" : area.name, points: $0.map(\.cg), age: .older)
            }
        }
        return GymMapPicture(
            floorId: floor.id, outline: floor.outline?.map(\.cg), walls: floor.walls, labels: floor.labels,
            patches: patches, dots: dots(of: boulders, reader: reader, like: like), open: sectionId, mats: floor.mats,
            climbing: floor.climbing, stairs: floor.stairs, hasLargeDots: true, cutsNames: true)
    }
}
