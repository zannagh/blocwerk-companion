import SwiftUI

/// What the owner of a new wall in a gym is told and confirms, each point on its own. The words are the website's.
struct WallCreateGymPoints: View {
    @Binding var checklist: PublicWallChecklist

    var body: some View {
        BWCard(title: "Public wall") {
            Text("A gym's wall is always public, and the gym's admins and moderators run it with you. You can take it out of "
                + "the gym at any time, and so can the gym's admins. It is then a private home wall again, with its members "
                + "and everything logged on it. Confirm each point:")
                .bwFont(.secondary)
                .foregroundStyle(.bwText)
            PublicWallPointRow(text: PublicWallChecklist.visitorsSeeText, isOn: $checklist.visitorsSee)
            PublicWallPointRow(text: PublicWallChecklist.newWallPhotoText, isOn: $checklist.photosLookedOver)
            PublicWallPointRow(text: PublicWallChecklist.membersText, isOn: $checklist.membersKnow)
        }
    }
}
