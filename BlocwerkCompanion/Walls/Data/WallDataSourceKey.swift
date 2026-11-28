import SwiftUI

extension EnvironmentValues {
    /// The wall screens' data source; nil before an instance is set.
    @Entry var wallDataSource: (any WallDataSource)?
}
