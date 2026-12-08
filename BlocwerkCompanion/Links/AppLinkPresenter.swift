import SwiftUI

/// Shows the web page an opened link asks for, over whatever is on screen (also before an instance is chosen). A wall
/// to open is the tab view's (`AppLinkModel.wallRequest`).
struct AppLinkPresenter: ViewModifier {
    @Bindable var model: AppLinkModel

    func body(content: Content) -> some View {
        content
            .sheet(item: $model.webPage) { page in
                WebPageSheet(url: page.url).ignoresSafeArea()
            }
    }
}
