import Foundation

/// The form's style and hold-type chips, from the wall's own lists.
extension BoulderEditorModel {
    /// The wall's styles (the built-in ones until the wall is read).
    var styleCatalog: BoulderStyleCatalog {
        data?.styleCatalog ?? .builtIn
    }

    /// The style chips: the wall's styles but hidden ones, plus a hidden one the boulder had or the form set, so it
    /// can be switched off and does not vanish under the finger.
    var styleOptions: [BoulderStyleOption] {
        styleCatalog.offered(current: styles | styleCatalog.value(of: loadedStyleNames))
    }

    /// Styles the revised boulder has that the app cannot read: shown as names, and kept by the save (`knownStyles`).
    /// A new variant cannot carry them, so its form names none.
    var keptStyleNames: [String] {
        isRevise ? styleCatalog.unknownNames(in: loadedStyleNames) : []
    }

    var holdTypeOptions: [BoulderStyleOption] {
        data?.holdTypeOptions ?? BoulderHoldTypeFlags.all
    }

    /// The set hold types by name, in the chips' order (what a revise sends).
    var holdTypeLabels: [String] {
        holdTypeOptions.filter { holdTypes & $0.flag != 0 }.map(\.label)
    }
}
