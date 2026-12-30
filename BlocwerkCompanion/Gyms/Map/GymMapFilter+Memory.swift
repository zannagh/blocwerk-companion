import Foundation

/// The filter as the instance keeps it.
extension GymMapFilter {
    init(_ memory: GymFilterMemory) {
        self.init(colors: memory.colors, from: LevelFilter.read(memory.from), to: LevelFilter.read(memory.to), like: memory.like.map { SectionTag(slug: $0) })
    }

    var memory: GymFilterMemory {
        GymFilterMemory(colors: colors, from: from, to: to, like: like?.slug)
    }
}
