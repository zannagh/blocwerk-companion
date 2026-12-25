import CoreGraphics

/// What the wall view's heat shows: kept while the view is there, also while the heat is off.
struct PanelHeat: Equatable {
    var isOn = false
    /// The numbers of the cloud, asked for with the # button.
    var showsCounts = false
    /// The colours were chosen.
    var wantsColours = false
    /// The boulders of every hold are known. Without them each hold would look never used.
    var isKnown = true
    /// At least one never used hold has its outline.
    var drawsUnused = false
    /// The measured size of the colours' legend.
    var legendSize = CGSize(width: 230, height: 46)

    /// Each hold in the colour of its usage step, in place of the cloud.
    var showsColours: Bool {
        wantsColours && isKnown
    }

    /// The colours are on the photo now.
    var coloursHolds: Bool {
        isOn && showsColours
    }

    /// The legend's size while it is the one on the photo; nil for the cloud's colour scale.
    var coloursLegend: CGSize? {
        showsColours ? legendSize : nil
    }
}
