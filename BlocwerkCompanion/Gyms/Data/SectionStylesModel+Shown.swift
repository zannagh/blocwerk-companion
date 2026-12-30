/// What the card shows, as the website's `SectionBoulderStyles`: all from the boulder as read and the pending vote.
extension SectionStylesModel {
    /// The vote as read, without what the gym has named since: that takes none of its three.
    func saved(_ detail: SectionBoulderDetail) -> Set<SectionTag> {
        (detail.myStyles?.tags ?? []).subtracting(detail.tags?.gym ?? [])
    }

    func mine(_ detail: SectionBoulderDetail) -> Set<SectionTag> {
        pending ?? saved(detail)
    }

    func isFull(_ detail: SectionBoulderDetail) -> Bool {
        mine(detail).count >= SectionStyleChoice.most
    }

    /// The number as read, with the reader's own tap on it.
    func count(of tag: SectionTag, in detail: SectionBoulderDetail) -> Int {
        let read = detail.tags?.climbers(tag) ?? 0
        let (was, now) = (saved(detail).contains(tag), mine(detail).contains(tag))
        return was == now ? read : max(0, read + (now ? 1 : -1))
    }

    /// What climbers say: styles first, the most named first.
    func listed(_ detail: SectionBoulderDetail) -> [SectionTag] {
        let own = detail.maySayStyles == true ? mine(detail) : []
        let all = SectionTag.ordered(SectionTag.all + (detail.tags?.voted ?? []) + Array(own))
        let shown = all.filter { tag in
            detail.tags?.namedByGym(tag) != true && (count(of: tag, in: detail) > 0 || own.contains(tag))
        }
        return shown.enumerated().sorted { a, b in
            if a.element.isStyle != b.element.isStyle {
                return a.element.isStyle
            }
            let (x, y) = (count(of: a.element, in: detail), count(of: b.element, in: detail))
            return x != y ? x > y : a.offset < b.offset
        }.map(\.element)
    }

    /// Those "Add another" offers.
    func offered(_ detail: SectionBoulderDetail) -> [SectionTag] {
        let shown = Set(listed(detail))
        return SectionTag.all.filter { detail.tags?.namedByGym($0) != true && !shown.contains($0) }
    }

    func logFirst(_ detail: SectionBoulderDetail) -> Bool {
        detail.maySayStyles != true && detail.mayTakePart && !detail.isSectionClosed && !detail.isArchived
    }

    /// What the reader said that no chip can take back: the gym has named it since, or they may not vote any more.
    func left(_ detail: SectionBoulderDetail) -> [SectionTag] {
        SectionTag.ordered(detail.myStyles?.tags ?? []).filter {
            detail.maySayStyles != true || detail.tags?.namedByGym($0) == true
        }
    }

    func hidden(_ detail: SectionBoulderDetail) -> Set<SectionTag> {
        detail.hiddenStyles?.tags ?? []
    }

    /// Those climbers named that show, which the gym may hide.
    func voted(_ detail: SectionBoulderDetail) -> [SectionTag] {
        let hidden = hidden(detail)
        return SectionTag.ordered(detail.tags?.voted ?? []).filter {
            !hidden.contains($0) && detail.tags?.namedByGym($0) != true
        }
    }

    /// For the people who run the gym, where there is something to hide or to show again.
    func mayHide(_ detail: SectionBoulderDetail) -> Bool {
        detail.hiddenStyles != nil && detail.mayTakePart && (!voted(detail).isEmpty || !hidden(detail).isEmpty)
    }

    /// Nothing from an instance without styles.
    func shows(_ detail: SectionBoulderDetail) -> Bool {
        guard let tags = detail.tags else {
            return false
        }
        return !left(detail).isEmpty || !tags.gym.isEmpty || !listed(detail).isEmpty || detail.maySayStyles == true
            || logFirst(detail) || mayHide(detail)
    }
}
