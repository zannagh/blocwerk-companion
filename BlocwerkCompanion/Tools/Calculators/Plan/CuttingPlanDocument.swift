import CoreTransferable
import SwiftUI
import UniformTypeIdentifiers

/// A cutting plan the share sheet can take: the PDF is drawn when it is shared, not before.
struct CuttingPlanDocument: Transferable {
    let title: String
    let fileName: String
    let content: @MainActor @Sendable () -> CuttingPlanContent

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(exportedContentType: .pdf) { document in
            let data = await MainActor.run { CuttingPlanPDF.data(for: document.content()) }
            let url = FileManager.default.temporaryDirectory.appending(path: document.fileName)
            try data.write(to: url, options: .atomic)
            return SentTransferredFile(url)
        }
    }
}
