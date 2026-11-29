import SwiftUI

/// Renders a cutting plan as a PDF: a front page, then one sheet per distinct piece. Drawn in vector, so lines and text
/// stay sharp when printed.
@MainActor
enum CuttingPlanPDF {
    static func data(for content: CuttingPlanContent) -> Data {
        let pieces = content.pieces
        var pages: [AnyView] = [AnyView(PlanFrontPage(content: content))]
        for (index, entry) in pieces.enumerated() {
            pages.append(AnyView(PlanPiecePage(
                piece: entry.piece, count: entry.count, thickness: content.thickness, bevelLabel: content.bevelLabel,
                number: index + 2, total: pieces.count + 1)))
        }
        return render(pages, title: content.title)
    }

    private static func render(_ pages: [AnyView], title: String) -> Data {
        let data = NSMutableData()
        var box = CGRect(x: 0, y: 0, width: PlanSheet.width, height: PlanSheet.height)
        let info: [CFString: Any] = [kCGPDFContextTitle: title]
        guard let consumer = CGDataConsumer(data: data as CFMutableData),
            let context = CGContext(consumer: consumer, mediaBox: &box, info as CFDictionary)
        else {
            return Data()
        }
        for page in pages {
            let renderer = ImageRenderer(content: page)
            renderer.render { _, draw in
                context.beginPDFPage(nil)
                draw(context)
                context.endPDFPage()
            }
        }
        context.closePDF()
        return data as Data
    }
}
