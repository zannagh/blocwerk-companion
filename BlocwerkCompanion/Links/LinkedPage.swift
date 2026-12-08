import Foundation

/// A web page a link opens in the in-app browser.
struct LinkedPage: Identifiable, Equatable {
    let url: URL

    var id: URL {
        url
    }
}
