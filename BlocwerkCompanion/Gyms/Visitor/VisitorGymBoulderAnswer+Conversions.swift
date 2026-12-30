extension VisitorGymBoulderAnswer {
    /// For the boulder's head. What a visitor is not sent stays empty, so that nothing on the page hints at it.
    var detail: SectionBoulderDetail {
        SectionBoulderDetail(
            id: boulder.id, gymId: gymId, gymName: "", sectionId: sectionId, sectionName: sectionName,
            isSectionClosed: false, name: boulder.name, grade: boulder.grade, holdColor: boulder.holdColor,
            setOn: boulder.setOn, rule: boulder.rule, isArchived: false, isTakenDown: false, addedBy: nil,
            addedByMe: false, mayTakePart: false, mayModerate: false, shownAs: .unknown,
            rating: SectionBoulderRating(average: nil, count: 0, mine: nil), logs: [], tags: tags, level: boulder.level,
            nextReset: nextReset)
    }

    /// The gym's word without any votes; nil from an instance without styles.
    private var tags: SectionTags? {
        boulder.styles == nil && boulder.holdTypes == nil
            ? nil : SectionTags(styles: boulder.styles ?? [], holdTypes: boulder.holdTypes ?? [])
    }
}
