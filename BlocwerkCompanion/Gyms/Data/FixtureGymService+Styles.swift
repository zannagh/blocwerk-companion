import Foundation
import Synchronization

/// The samples of `-bwStyles YES`. The vote is remembered, because the page reads itself again after it.
extension FixtureGymService {
    private static let votes = Mutex<[UUID: SectionStyleChoice]>([:])

    func say(_ choice: SectionStyleChoice, about boulderId: UUID, in gymId: UUID) async throws -> SectionStyleAnswer {
        Self.votes.withLock { $0[boulderId] = choice.tags.isEmpty ? nil : choice }
        return SectionStyleAnswer(tags: Self.sampleTags(boulderId), mine: Self.myStyles(boulderId))
    }

    static func myStyles(_ boulderId: UUID) -> SectionStyleChoice? {
        votes.withLock { $0[boulderId] }
    }

    static func tagged(_ boulder: SectionBoulder) -> SectionBoulder {
        var boulder = boulder
        boulder.tags = sampleTags(boulder.id)
        return boulder
    }

    /// Nil without the launch argument, so that the other pictures stay as they are.
    static func sampleTags(_ boulderId: UUID) -> SectionTags? {
        guard DebugLaunch.showsStyles else {
            return nil
        }
        var tags = base(boulderId)
        for tag in SectionTag.ordered(myStyles(boulderId)?.tags ?? []) where !tags.namedByGym(tag) {
            add(tag, to: &tags)
        }
        return tags
    }

    private static func base(_ boulderId: UUID) -> SectionTags {
        let dynamic = { (count: Int) in [SectionTagCount(name: "Dynamic", count: count)] }
        if let sample = now.first(where: { $0.id == boulderId }) {
            switch sample.name {
            case "Yellow":
                return SectionTags(
                    styles: ["Technical"], votedStyles: dynamic(1) + [SectionTagCount(name: "Power", count: 1)],
                    votedHoldTypes: [SectionTagCount(name: "Crimp", count: 1)])
            case "Left arete": return SectionTags(styles: ["Dynamic"])
            case "Black": return SectionTags(votedStyles: dynamic(3))
            default: return SectionTags()
            }
        }
        // The map's: by the number in the id, which puts a flashed one among the pale.
        switch Int(boulderId.uuid.15) % 4 {
        case 0: return SectionTags(styles: ["Dynamic"])
        case 1: return SectionTags(votedStyles: dynamic(2))
        case 2: return SectionTags(votedStyles: dynamic(1))
        default: return SectionTags()
        }
    }

    private static func add(_ tag: SectionTag, to tags: inout SectionTags) {
        var counts = tag.isStyle ? tags.votedStyles : tags.votedHoldTypes
        let count = tags.climbers(tag) + 1
        counts.removeAll { SectionTag(isStyle: tag.isStyle, name: $0.name) == tag }
        counts.append(SectionTagCount(name: tag.name, count: count))
        if tag.isStyle {
            tags.votedStyles = counts
        } else {
            tags.votedHoldTypes = counts
        }
    }
}
