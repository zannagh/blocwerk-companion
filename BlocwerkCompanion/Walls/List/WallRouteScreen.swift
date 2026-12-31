import SwiftUI

/// The page of a route on the Walls tab.
struct WallRouteScreen: View {
    let route: WallRoute

    @Environment(\.showWallList) private var showWallList

    var body: some View {
        switch route {
        case .wall(let wallId):
            WallView(wallId: wallId)
        case .wallPage(let wallId, let page):
            WallView(wallId: wallId, page: page)
        case .boulder(let wallId, let boulderId):
            BoulderView(wallId: wallId, boulderId: boulderId)
        case .member(let userId, let wallId):
            MemberProfileView(userId: userId, wallId: wallId)
        case .chooseHome:
            ChooseHomePage()
        case .createWall:
            WallCreateView()
        case .createGymWall(let gymId, let gymName):
            WallCreateView(gymId: gymId, gymName: gymName)
        case .gym(let gymId):
            GymPage(gymId: gymId)
        case .gymPlan(let gymId):
            SettingPlanPage(gymId: gymId)
        case .gymSections(let gymId):
            GymManageSectionsPage(gymId: gymId)
        case .gymSettings(let gymId):
            GymSettingsPage(gymId: gymId)
        case .gymReports(let gymId):
            GymReportsPage(gymId: gymId)
        case .gymInvitation(let token):
            GymInvitationPage(token: token)
        case .suggestGym:
            GymSuggestPage()
        case .addGym:
            GymAddPage()
        case .gymSection(let gymId, let sectionId, let isArchive):
            SectionPage(gymId: gymId, sectionId: sectionId, isArchive: isArchive)
        case .sectionBoulder(let gymId, let sectionId, let boulderId):
            SectionBoulderPage(gymId: gymId, sectionId: sectionId, boulderId: boulderId)
        case .addSectionBoulders(let gymId, let sectionId):
            SectionBoulderAddPage(gymId: gymId, sectionId: sectionId)
        case .editSectionBoulder(let gymId, let sectionId, let boulderId):
            SectionBoulderEditPage(gymId: gymId, sectionId: sectionId, boulderId: boulderId)
        case .newBoulder(let wallId, let origin):
            BoulderEditorView(wallId: wallId, mode: .create(variantOf: origin))
        case .editBoulder(let wallId, let boulderId):
            BoulderEditorView(wallId: wallId, mode: .revise(boulderId))
        case .markVariants(let wallId, let boulderId):
            MarkVariantPage(wallId: wallId, boulderId: boulderId)
        case .wallSettings(let wallId):
            WallSettingsView(wallId: wallId)
        case .wallScan(let wallId):
            WallScanModeView(wallId: wallId)
        case .scanFirst(let wallId):
            ScanFirstContinuePage(wallId: wallId)
        case .panelPhotos(let wallId):
            PanelPhotosPage(wallId: wallId)
        case .wallDangerZone(let wallId):
            WallDangerZoneView(wallId: wallId) { showWallList() }
        case .wallUpdate(let wallId):
            WallUpdatePage(wallId: wallId)
        case .wallReports(let wallId):
            LinkedWallReports(wallId: wallId)
        case .holdEditor(let wallId, let panelId):
            HoldEditorPage(wallId: wallId, startPanelId: panelId)
        case .panelLinks(let wallId):
            PanelLinkPage(wallId: wallId)
        case .wallBorder(let wallId):
            WallBorderPage(wallId: wallId)
        case .view3D(let wallId, let boulderId):
            View3DPage(wallId: wallId, boulderId: boulderId)
        case .holdInventory(let wallId):
            HoldInventoryPage(wallId: wallId)
        }
    }
}
