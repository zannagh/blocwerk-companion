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

    /// The wall's hold types (the built-in ones until the wall is read, or from an older instance).
    var holdTypeCatalog: BoulderHoldTypeCatalog {
        data?.holdTypeCatalog ?? .builtIn
    }

    /// The hold-type chips: the wall's types but hidden ones, plus a hidden one the boulder had or the form set.
    var holdTypeOptions: [BoulderStyleOption] {
        holdTypeCatalog.offered(current: holdTypes | holdTypeCatalog.value(of: loadedHoldTypeNames))
    }

    /// Hold types the revised boulder has that the app cannot read: shown as names, and kept by the save
    /// (`knownHoldTypes`).
    var keptHoldTypeNames: [String] {
        isRevise ? holdTypeCatalog.unknownNames(in: loadedHoldTypeNames) : []
    }

    /// The set hold types as a revise sends them, in the chips' order: built-in names, `custom-<bit>` for the wall's own.
    var holdTypeKeys: [String] {
        holdTypeCatalog.keys(of: holdTypes)
    }
}
