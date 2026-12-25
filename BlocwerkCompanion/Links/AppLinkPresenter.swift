import SwiftUI

/// Shows what an opened link asks for over whatever is on screen (also before an instance is chosen): a visitor
/// link's landing, or the web page. A wall or gym to open is the tab view's (`AppLinkModel.wallRequest`
/// and `gymPages`).
struct AppLinkPresenter: ViewModifier {
    @Bindable var model: AppLinkModel

    @Environment(InstanceStore.self) private var instances

    func body(content: Content) -> some View {
        content
            .sheet(item: $model.visit) { link in
                VisitView(link: link, api: api(for: link)) { model.wallRequest = WallRequest(wallId: $0) }
            }
            .sheet(item: $model.webPage) { page in
                WebPageSheet(url: page.url).ignoresSafeArea()
            }
    }

    /// Signed in to the link's instance, the reads carry the device key (the instance tells a member apart).
    private func api(for link: VisitLink) -> VisitAPI {
        #if DEBUG
        if DebugLaunch.visitSample {
            return VisitAPI(origin: link.origin, session: FixtureVisitProtocol.session())
        }
        #endif
        return VisitAPI.forLink(link) { [auth = instances.auth] instance in try await auth.storedKey(for: instance) }
    }
}
