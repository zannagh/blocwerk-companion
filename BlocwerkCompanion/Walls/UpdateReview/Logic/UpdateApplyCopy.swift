import Foundation

/// The words around Apply (the web's `ReviewApplyPanel` and `RefreshFlow`).
enum UpdateApplyCopy {
    static func applyLabel(_ s: RefreshSummary) -> String {
        s.fullRevision == nil ? "Apply update" : "Start the wall over"
    }

    /// Asked before Apply.
    static func question(_ s: RefreshSummary, open: Int) -> String {
        if let revision = s.fullRevision {
            let archived = ReviewCopy.plural(revision.bouldersArchived.count, "boulder")
            return "Start the wall over now? \(revision.oldHoldsRetired) old holds are retired, \(revision.holdsCreated) new holds are "
                + "created and \(archived) \(revision.bouldersArchived.count == 1 ? "is" : "are") archived. This cannot be undone from the app."
        }
        let removed = s.removed > 0 ? " \(ReviewCopy.plural(s.removed, "old hold")) \(s.removed == 1 ? "is" : "are") removed." : ""
        return "Apply the update now? \(s.refound) holds are found again, \(s.newHolds) are new, \(s.keptInPlace) stay where they were."
            + "\(removed) \(ReviewCopy.openLine(open)) The new photos and holds go live; the old ones stay as history."
    }

    /// Why Apply waits, or that nothing is live yet.
    static func note(unsaved: Int, writing: Bool, run: UpdateRunState?, applying: Bool) -> String {
        if unsaved > 0 {
            return "\(ReviewCopy.plural(unsaved, "answer")) not saved: retry them first."
        }
        if applying {
            return "Applying the update…"
        }
        if writing {
            return "Saving your answers…"
        }
        if run?.check3DPending == true {
            return "Checking against the new 3D model…"
        }
        if run?.summaryUpdating == true {
            return "Working out what Apply changes…"
        }
        return "Nothing is live yet."
    }

    static let stoppedFollowing = "Lost track of the update: the instance did not answer several times in a row. Pull to read it again."

    static let applyNotPickedUp = "The instance has not started the update yet. Try again later, or pull to read it again."

    static let discardQuestion = "Discard this panel update? The panels keep their current photos and holds."

    /// After Apply: done, what went to the archive, and what was left for the look-over.
    static func done(_ run: UpdateRunState) -> String {
        let archived = if !run.bouldersToArchive.isEmpty {
            " \(UpdateRunCopy.archivedTitle(run.bouldersToArchive.count)); the wall's overview has the list."
        } else if run.archivedByStartOver > 0 {
            " \(UpdateRunCopy.archivedTitle(run.archivedByStartOver))."
        } else {
            ""
        }
        guard let lookOver = run.lookOver, lookOver.openFindings > 0 else {
            return "Done. The new photos and holds are live.\(archived)"
        }
        let findings = lookOver.openFindings == 1 ? "1 finding is" : "\(lookOver.openFindings) findings are"
        return "Done. The new photos and holds are live. \(findings) left for the wall look-over.\(archived)"
    }

    static func failed(_ run: UpdateRunState) -> String {
        "\(UpdateRunCopy.failedTitle). \(UpdateRunCopy.failedText(run.error))"
    }
}

extension UpdateApplyCopy {
    /// "Green: moved 42 mm (Sunrise)".
    static func movedLine(_ moved: MovedHoldLine) -> String {
        let boulders = moved.boulders.isEmpty ? "" : " (\(moved.boulders.joined(separator: ", ")))"
        return "\(moved.holdName ?? "A hold"): \(moved.text)\(boulders)"
    }
}
