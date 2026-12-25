import SwiftUI

/// The App tab: the home wall, the grading system, notifications, and this iPhone's saved walls,
/// theme and zoom lens.
struct ProfileAppSection: View {
    let profile: MeProfile
    let model: ProfileViewModel

    var body: some View {
        VStack(spacing: BWSpace.xxl) {
            if profile.isAdmin {
                BWCard {
                    WebLinkRow(
                        title: "Administration", hint: "The installation-wide dashboard", path: "/administration")
                }
            }
            HomeWallCard(profile: profile, model: model)
            gradeScale
            NotificationsCard(profile: profile, model: model)
            // An instance that says the answer itself has its card on the Account tab.
            if profile.showsSharingSwitch {
                PublicSharingCard(profile: profile, model: model)
                    .revealedForPublicSharing()
            }
            HealthSettingsCard()
            OfflineStorageCard()
            AppearanceCard()
            LensCard()
        }
    }

    private var gradeScale: some View {
        BWCard(title: "Preferred grading system") {
            Picker("Preferred grading system", selection: Binding(
                get: { profile.prefersFontGrades },
                set: { font in Task { await model.setGradeScale(preferFont: font) } })
            ) {
                Text("Fontainebleau").tag(true)
                Text("V-Scale").tag(false)
            }
            .pickerStyle(.segmented)
            Text("The scale new and revised boulders open on when you enter a grade.")
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
            FieldError(text: model.errors[.gradeScale])
        }
    }
}
