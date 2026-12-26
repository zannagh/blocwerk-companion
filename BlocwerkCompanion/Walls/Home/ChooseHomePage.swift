import SwiftUI

/// Home while there is no home wall to open: asks for one. Also where a home wall that is not known yet is read.
struct ChooseHomePage: View {
    @Environment(InstanceStore.self) private var instances

    var body: some View {
        if let service = ProfileServices.current(instances: instances) {
            ChooseHomeContent(
                service: service,
                publicWalls: DebugLaunch.samplePublicWalls ?? PublicWallsAPI(instance: instances.active),
                access: AccessRequestAPI.home(on: instances),
                gyms: GymServices.service(for: instances))
        }
    }
}
