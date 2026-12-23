import Foundation

/// The words of one of the two "what others see of you" cards, as on the website.
struct ShownAsText: Sendable {
    let title: String
    let question: String
    let nothing: String
    let madeUp: String
    let name: String
    /// Why the made-up name is no answer any more.
    let madeUpRefused: String
    /// What saving the answer changes, one sentence for each.
    let toNothing: String
    let toMadeUp: String
    let toName: String
    /// What no answer changes.
    let staysTheSame: [String]

    /// What others see with the answer.
    func meaning(_ answer: ShownAs) -> String {
        switch answer {
        case .nothing: nothing
        case .madeUp: madeUp
        case .name: name
        }
    }

    func consequence(_ answer: ShownAs) -> String {
        switch answer {
        case .nothing: toNothing
        case .madeUp: toMadeUp
        case .name: toName
        }
    }

    static let publicWalls = ShownAsText(
        title: "Public walls",
        question: "What do visitors see of you who are not members of the wall? Members of your walls see you as before.",
        nothing: "No comments, no climbs, no scores, no videos. Boulders you set stay on the wall, by “a setter”.",
        madeUp: "The boulders you set, your climbs, your scores where the wall shows its leaderboard, and comments you write "
            + "after you have closed our notice. The name changes with every visit. No picture and no videos.",
        name: "All of that with your name, your picture and your videos, and all your comments, also old ones.",
        madeUpRefused: "Not possible any more: visitors have seen your name on your comments and climbs.",
        toNothing: "Visitors stop seeing you, at the latest when they load the page again. What somebody has already read or "
            + "copied can’t be taken back.",
        toMadeUp: "Visitors see your boulders, climbs and scores again, also from the time in between. Of your comments they "
            + "read only those you write from now on.",
        toName: "Visitors then know which comments and climbs are yours. You can’t go back to a made-up name after that, only "
            + "to “Nothing”.",
        staysTheSame: [
            "Unless your answer is “My name”, we take your name out of other people’s comments for visitors, where we "
                + "recognise it.",
            "A boulder’s name and its rules stay as they were written, also with your name in them.",
            "Photos of the wall stay public, also with you in them. They are not part of this setting.",
        ])

    static let gyms = ShownAsText(
        title: "Gyms",
        question: "What does everybody who is signed in see of you in the sections of a gym? Your answer for public walls does "
            + "not count here.",
        nothing: "No comments and no videos. Boulders you add stay and don’t say whose they are.",
        madeUp: "Your comments, under a name that is another one on every boulder and every visit. Your videos are shown to "
            + "you alone.",
        name: "Your comments and videos with your name, also old ones, and your name on boulders you add. No picture.",
        madeUpRefused: "Not possible any more: others have seen your name with your comments.",
        toNothing: "Others stop seeing your comments and videos there, at the latest when they load the page again. What "
            + "somebody has already read or copied can’t be taken back.",
        toMadeUp: "Others read your comments there again, also those you wrote in between.",
        toName: "Others then know which comments are yours and can watch your videos. You can’t go back to a made-up name after "
            + "that, only to “Nothing”.",
        staysTheSame: [
            "The gym’s admins and moderators see the same as everybody else.",
            "Your vote on a grade counts as a number, without a name.",
            "You still see your own comments and videos there.",
        ])
}
