import SwiftUI

extension EnvironmentValues {
    @Entry var openPublicGym: ((PublicGymVisit) -> Void)?
}

/// "Gyms" under the public walls, signed out only.
struct PublicGymsSection: View {
    @Environment(InstanceStore.self) private var instances
    @Environment(AuthStore.self) private var auth
    @Environment(\.openPublicGym) private var open

    var body: some View {
        if !auth.state.isSignedIn, let api = VisitorGymAPI.current(instances.active), let open {
            PublicGymsList(api: api, open: open)
                .id(api.instance)
        }
    }
}
