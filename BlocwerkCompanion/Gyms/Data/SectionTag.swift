import Foundation

/// One style or one hold type a gym's boulder can have. A name the app does not know (a newer server) is kept as it is
/// written, so that it is shown and sent back unchanged.
struct SectionTag: Hashable, Identifiable, Sendable {
    let isStyle: Bool
    let name: String

    /// A known name takes the app's spelling, however the server wrote it.
    init(isStyle: Bool, name: String) {
        self.isStyle = isStyle
        // As the server writes it, nearly always. The map asks this for every boulder on every frame it is dragged.
        if (isStyle ? Self.styleLabels : Self.holdLabels).contains(name) {
            self.name = name
            return
        }
        let known = Self.options(isStyle: isStyle).first { Self.key($0.label) == Self.key(name) }
        self.name = known?.label ?? name
    }

    var id: String { "\(isStyle ? "style" : "hold") \(name)" }

    var icon: String { option?.icon ?? (isStyle ? BoulderStyleCatalog.customIcon : "hold-custom") }

    var description: String { option?.description ?? "" }

    private var option: BoulderStyleOption? {
        Self.options(isStyle: isStyle).first { $0.label == name }
    }

    /// The built-in ones: the styles first, each in its fixed order.
    static let all: [SectionTag] = BoulderStyleFlags.all.map { SectionTag(isStyle: true, name: $0.label) }
        + BoulderHoldTypeFlags.all.map { SectionTag(isStyle: false, name: $0.label) }

    /// Each once, in the fixed order, the unknown ones after the known.
    static func ordered(_ tags: some Sequence<SectionTag>) -> [SectionTag] {
        func rank(_ tag: SectionTag) -> (Int, Int, String) {
            (all.firstIndex(of: tag) ?? all.count, tag.isStyle ? 0 : 1, tag.name)
        }
        return Set(tags).sorted { rank($0) < rank($1) }
    }

    /// Those at least one of these boulders has, by the gym's word or by a vote.
    static func offered(_ boulders: [SectionTags?]) -> [SectionTag] {
        ordered(boulders.flatMap { $0?.every ?? [] })
    }

    private static let styleLabels = Set(BoulderStyleFlags.all.map(\.label))
    private static let holdLabels = Set(BoulderHoldTypeFlags.all.map(\.label))

    private static func options(isStyle: Bool) -> [BoulderStyleOption] {
        isStyle ? BoulderStyleFlags.all : BoulderHoldTypeFlags.all
    }

    private static func key(_ name: String) -> String {
        name.lowercased().replacingOccurrences(of: " ", with: "").replacingOccurrences(of: "-", with: "")
    }
}
