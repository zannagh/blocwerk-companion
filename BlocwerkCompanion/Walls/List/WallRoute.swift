import Foundation

/// A page pushed on the Walls tab.
enum WallRoute: Hashable {
    case wall(UUID)
    /// A wall opened on one of its pages.
    case wallPage(wallId: UUID, page: WallPage)
    case boulder(wallId: UUID, boulderId: UUID)
    /// A person's profile; with the wall it was opened from, which their report names.
    case member(UUID, wallId: UUID? = nil)
    /// "Choose your home", where Home leads while there is none to open.
    case chooseHome
    /// "+ New Wall".
    case createWall
    /// "Add a wall" to a gym, for the people who run it.
    case createGymWall(gymId: UUID, gymName: String)
    /// A public gym.
    case gym(UUID)
    /// A gym's setting plan, for the people who run it.
    case gymPlan(UUID)
    /// All sections of a gym, to add, change and close them, for the people who run it.
    case gymSections(UUID)
    /// A gym's name, address and team, for the people who run it.
    case gymSettings(UUID)
    /// What was reported in a gym's sections, for the people who run it.
    case gymReports(UUID)
    /// An invitation to help run a gym, by what stands behind the # of its link.
    case gymInvitation(token: String)
    /// "Suggest a gym".
    case suggestGym
    /// "Add a gym".
    case addGym
    /// The boulders of a gym's section, or those that stood there before.
    case gymSection(gymId: UUID, sectionId: UUID, isArchive: Bool = false)
    /// A boulder of a gym's section; without the section from a link, which does not name it.
    case sectionBoulder(gymId: UUID, sectionId: UUID?, boulderId: UUID)
    /// "Add boulders" to a gym's section.
    case addSectionBoulders(gymId: UUID, sectionId: UUID)
    /// "Edit" for a boulder of a gym's section.
    case editSectionBoulder(gymId: UUID, sectionId: UUID, boulderId: UUID)
    /// The setter form: a new boulder, or a variant of one.
    case newBoulder(wallId: UUID, variantOf: UUID?)
    /// The setter form for an existing boulder (revise, or edit a draft).
    case editBoulder(wallId: UUID, boulderId: UUID)
    /// "Mark Variant" for a boulder.
    case markVariants(wallId: UUID, boulderId: UUID)
    /// A wall admin's pages.
    case wallSettings(UUID)
    case wallScan(UUID)
    /// The scan steps of a wall made with "Create Wall and scan", continued from the wall's page.
    case scanFirst(UUID)
    case panelPhotos(UUID)
    case wallDangerZone(UUID)
    /// The review of the wall's update, and its reports, as pages a notification opens.
    case wallUpdate(UUID)
    case wallReports(UUID)
    /// The per-panel hold editor, for the wall's hold editors; with a panel, opened on its photo.
    case holdEditor(UUID, panelId: UUID? = nil)
    /// "Link holds across panels", for the wall's hold editors.
    case panelLinks(UUID)
    /// The line around the wall on the centre photo, for the wall's admins.
    case wallBorder(UUID)
    /// The wall's 3D view, or with a boulder, its holds in 3D.
    case view3D(wallId: UUID, boulderId: UUID?)
    /// The wall's holds by product.
    case holdInventory(UUID)

    /// The same page on the web app.
    var webPath: String {
        switch self {
        case .wall(let wallId):
            "/walls/\(WallPaths.id(wallId))"
        case .wallPage(let wallId, let page):
            "/walls/\(WallPaths.id(wallId))?view=\(page.rawValue)"
        case .boulder(let wallId, let boulderId):
            "/walls/\(WallPaths.id(wallId))/boulders/\(WallPaths.id(boulderId))"
        case .member(let userId, _):
            "/profile/\(WallPaths.id(userId))"
        case .chooseHome:
            "/home/choose"
        case .createWall:
            "/walls/create"
        case .createGymWall(let gymId, _):
            "/gyms/\(WallPaths.id(gymId))/walls/create"
        case .gym(let gymId):
            "/gyms/\(WallPaths.id(gymId))"
        case .gymPlan(let gymId):
            "/gyms/\(WallPaths.id(gymId))/plan"
        case .gymSections(let gymId):
            "/gyms/\(WallPaths.id(gymId))/manage-sections"
        case .gymSettings(let gymId):
            "/gyms/\(WallPaths.id(gymId))/settings"
        case .gymReports(let gymId):
            "/gyms/\(WallPaths.id(gymId))/reports"
        // Without the token, which must be in no address that is asked for.
        case .gymInvitation:
            "/gyms/invitation"
        case .suggestGym:
            "/gyms/suggest"
        case .addGym:
            "/gyms/create"
        case .gymSection(let gymId, let sectionId, let isArchive):
            "/gyms/\(WallPaths.id(gymId))/sections/\(WallPaths.id(sectionId))" + (isArchive ? "?archive=true" : "")
        case .sectionBoulder(let gymId, _, let boulderId):
            "/gyms/\(WallPaths.id(gymId))/boulders/\(WallPaths.id(boulderId))"
        case .addSectionBoulders(let gymId, let sectionId):
            "/gyms/\(WallPaths.id(gymId))/sections/\(WallPaths.id(sectionId))/add"
        case .editSectionBoulder(let gymId, _, let boulderId):
            "/gyms/\(WallPaths.id(gymId))/boulders/\(WallPaths.id(boulderId))/edit"
        case .newBoulder(let wallId, let origin):
            "/walls/\(WallPaths.id(wallId))/boulders/create" + (origin.map { "?variantOf=\(WallPaths.id($0))" } ?? "")
        case .editBoulder(let wallId, let boulderId):
            "/walls/\(WallPaths.id(wallId))/boulders/\(WallPaths.id(boulderId))/revise"
        case .markVariants(let wallId, let boulderId):
            "/walls/\(WallPaths.id(wallId))/boulders/\(WallPaths.id(boulderId))/variants"
        case .holdEditor(let wallId, _), .panelLinks(let wallId):
            "/walls/\(WallPaths.id(wallId))"
        case .wallSettings(let wallId), .wallScan(let wallId), .scanFirst(let wallId), .panelPhotos(let wallId),
             .wallDangerZone(let wallId), .wallBorder(let wallId):
            "/walls/\(WallPaths.id(wallId))?view=settings"
        case .wallUpdate(let wallId):
            "/walls/\(WallPaths.id(wallId))/update"
        case .wallReports(let wallId):
            "/walls/\(WallPaths.id(wallId))/reports"
        case .view3D(let wallId, let boulderId):
            "/walls/\(WallPaths.id(wallId))/3d" + (boulderId.map { "?boulder=\(WallPaths.id($0))" } ?? "")
        case .holdInventory(let wallId):
            "/walls/\(WallPaths.id(wallId))/inventory"
        }
    }
    /// The wall the route names: a person's profile also carries the wall it was opened from.
    var namedWallId: UUID? {
        if case .member(_, let from) = self {
            return from
        }
        return wallId
    }

    /// The wall's own page, as against a page pushed from it.
    var isWallPage: Bool {
        switch self {
        case .wall, .wallPage: true
        default: false
        }
    }

    /// The wall the page belongs to; nil for pages of no wall (a profile, "+ New Wall", a gym).
    var wallId: UUID? {
        switch self {
        case .wall(let id), .wallSettings(let id), .wallScan(let id), .scanFirst(let id), .panelPhotos(let id),
             .wallDangerZone(let id), .wallUpdate(let id), .wallReports(let id), .holdEditor(let id, _),
             .panelLinks(let id), .holdInventory(let id), .wallBorder(let id):
            id
        case .wallPage(let id, _), .boulder(let id, _), .newBoulder(let id, _), .editBoulder(let id, _),
             .markVariants(let id, _), .view3D(let id, _):
            id
        case .member, .chooseHome, .createWall, .createGymWall, .gym, .gymPlan, .gymSections, .gymSettings,
             .gymReports, .gymInvitation, .suggestGym, .addGym,
             .gymSection, .sectionBoulder, .addSectionBoulders,
             .editSectionBoulder:
            nil
        }
    }
}
