import Foundation

/// One reader's files on disk: the documents, photos and scan files of an account on an instance, of its demo wall
/// (under `demo@host`, beside and never inside an account's folders) or of a public wall.
struct WallCacheFolders {
    let documents: ShaFileStore
    let scanFiles: ShaFileStore
    let images: ShaFileStore
}
