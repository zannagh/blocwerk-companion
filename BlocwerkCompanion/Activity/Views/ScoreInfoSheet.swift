import SwiftUI

/// "How the score works", the web page's explanation word for word.
struct ScoreInfoSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.xl) {
            HStack {
                Text("How the score works").bwFont(.sectionTitle).foregroundStyle(.bwTextHeading)
                Spacer()
                Button("Close", systemImage: "xmark") { dismiss() }
                    .labelStyle(.iconOnly).foregroundStyle(.bwTextSecondary)
            }
            ScrollView {
                VStack(alignment: .leading, spacing: BWSpace.m) {
                    heading("Boulder score")
                    paragraph("Your boulder score is a rolling 60-day rating: only sends from the last 60 days count, and older sends gradually drop out. Projects and failed attempts don't count — only climbs you've sent.")
                    paragraph("Each climb counts once (its best result), and every send is worth points based on its grade — harder grades are worth more. A flash (sent first try) adds a small bonus on top. Your score is the average of your ten highest-scoring sends in the window; with fewer than ten, it averages what you have. The ~grade beside the number is that score translated back to the nearest grade.")
                    paragraph("Both climbs logged here and ascents imported from TopLogger feed into the score.")
                    heading("Progression")
                    paragraph("The boulder chart plots that same rolling rating over time. Each point is your rating as of the end of that day, week, or month (its trailing 60-day window), so the line moves smoothly rather than spiking on a single big session.")
                    paragraph("The two selectors control the view: one sets how far back the chart reaches (14 days up to a year), the other the bucket size (day, week, or month).")
                    paragraph("Training and Volume work differently — each bar totals only that period's own hangboard/pull-up work and minutes trained, rather than rolling forward.")
                    paragraph("Effort is the average of your own ratings, and load is effort times minutes, added up. Activities without a rating are left out of both.")
                }
            }
            Button("Got it") { dismiss() }.buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
        }
        .padding(BWSpace.xxxl)
        .presentationBackground(.bwBgSurface)
    }

    private func heading(_ text: String) -> some View {
        Text(text).bwFont(.itemName).foregroundStyle(.bwTextHeading).padding(.top, BWSpace.s)
    }

    private func paragraph(_ text: String) -> some View {
        Text(text).bwFont(.secondary).foregroundStyle(.bwTextSecondary).lineSpacing(3)
    }
}
