import Foundation

/// What Browse during a session asks of a page.
extension WallRoute {
    /// The boulder whose own page this is.
    var boulderId: UUID? {
        switch self {
        case .boulder(_, let id), .sectionBoulder(_, _, let id): id
        default: nil
        }
    }

    /// The wall or gym of the boulder whose own page this is.
    var boulderPlace: SessionPlace? {
        switch self {
        case .boulder(let wallId, _): .wall(wallId)
        case .sectionBoulder(let gymId, _, _): .gym(gymId)
        default: nil
        }
    }

    /// The pages from its place's browser to this one: a gym's boulder is under its section.
    var way: [WallRoute] {
        if case .sectionBoulder(let gymId, let sectionId?, _) = self {
            return [.gymSection(gymId: gymId, sectionId: sectionId), self]
        }
        return [self]
    }

    /// A page where something is being made or changed, as against one to look at.
    var isWork: Bool {
        switch self {
        case .wall, .wallPage, .boulder, .member, .chooseHome, .gym, .gymPlan, .gymSection, .sectionBoulder, .view3D, .holdInventory:
            false
        case .createWall, .createGymWall, .addGym, .addSectionBoulders, .editSectionBoulder, .newBoulder, .editBoulder,
             .markVariants, .wallSettings, .wallScan, .scanFirst, .panelPhotos, .wallDangerZone, .wallUpdate,
             .wallReports, .wallBorder, .holdEditor, .panelLinks, .gymSections, .gymSettings, .gymReports, .gymInvitation,
             .suggestGym:
            true
        }
    }
}
