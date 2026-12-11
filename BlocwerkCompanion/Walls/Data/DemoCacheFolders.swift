import Foundation

/// The demo wall's files on disk: its documents, photos and scan files, under `demo@host` beside (never inside) an
/// account's folders.
struct DemoCacheFolders {
    let documents: ShaFileStore
    let scanFiles: ShaFileStore
    let images: ShaFileStore
}
