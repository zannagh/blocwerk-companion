import SwiftUI

/// Where a floor that is smaller than the free part of the view stands: in its middle. `box` is the floor's own extent,
/// `insets` what a panel or the legend covers.
struct Centring: Equatable, Sendable {
    let box: CGRect
    let insets: EdgeInsets
}
