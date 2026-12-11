import SwiftUI

extension EnvironmentValues {
    /// Whether the wall screens' reader may only look (the demo wall, a share link): every write control gives way to
    /// "Sign in to …". Without a source nothing says the reader may write, so they may not.
    var wallIsReadOnly: Bool {
        wallDataSource?.isReadOnly ?? true
    }

    /// The write controls the wall screens show for this reader (`WallGates`).
    var wallGates: WallGates {
        WallGates(isReadOnly: wallIsReadOnly)
    }

    /// Takes the reader to the sign-in (the Profile tab); nil where there is no way there.
    @Entry var openSignIn: (() -> Void)?
}
