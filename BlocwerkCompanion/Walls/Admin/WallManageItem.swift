import Foundation

/// A row of the overview's "Manage this wall" card. Which rows show follows the reader's role on the wall.
enum WallManageItem: String, CaseIterable, Identifiable, Sendable {
    case settings
    case panelPhotos
    case scans
    case editHolds
    case linkHolds
    case border

    var id: Self { self }

    var title: String {
        switch self {
        case .settings: "Wall Settings"
        case .panelPhotos: "Panel photos"
        case .scans: "3D scans"
        case .editHolds: "Edit holds"
        case .linkHolds: PanelLinkText.title
        case .border: WallBorderText.title
        }
    }

    var symbol: String {
        switch self {
        case .settings: "slider.horizontal.3"
        case .panelPhotos: "rectangle.on.rectangle.angled"
        case .scans: "camera.metering.matrix"
        case .editHolds: "hand.point.up.left"
        case .linkHolds: "link"
        case .border: "lasso"
        }
    }

    func route(_ wallId: UUID) -> WallRoute {
        switch self {
        case .settings: .wallSettings(wallId)
        case .panelPhotos: .panelPhotos(wallId)
        case .scans: .wallScan(wallId)
        case .editHolds: .holdEditor(wallId)
        case .linkHolds: .panelLinks(wallId)
        case .border: .wallBorder(wallId)
        }
    }

    /// The admin pages for an admin, the hold pages for everyone who may edit holds; a moderator changes one of the
    /// settings too. Where the role is not known
    /// (offline), panel photos prepared on this iPhone can still be continued.
    static func rows(isAdmin: Bool?, mayEditHolds: Bool, hasPreparedPhotos: Bool) -> [WallManageItem] {
        var rows: [WallManageItem] = []
        if isAdmin == true {
            rows += [.settings, .panelPhotos, .scans]
        } else if isAdmin == nil, hasPreparedPhotos {
            rows.append(.panelPhotos)
        } else if isAdmin == false, mayEditHolds {
            rows.append(.settings)
        }
        if mayEditHolds {
            rows += [.editHolds, .linkHolds]
        }
        if isAdmin == true {
            rows.append(.border)
        }
        return rows
    }
}
