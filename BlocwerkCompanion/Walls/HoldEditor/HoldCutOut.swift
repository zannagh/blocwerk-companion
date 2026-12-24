import SwiftUI

/// A small square of the photo around a hold, with its outline.
struct HoldCutOut: View {
    let hold: EditedHold
    let photo: UIImage

    private let side: CGFloat = 54

    var body: some View {
        let box = HoldOutline.box(hold)
        let longest = max(box.width * photo.size.width, box.height * photo.size.height, 1)
        let scale = side / (longest * 1.25)
        let size = CGSize(width: photo.size.width * scale, height: photo.size.height * scale)
        let offset = CGSize(width: side / 2 - box.midX * size.width, height: side / 2 - box.midY * size.height)
        ZStack(alignment: .topLeading) {
            Image(uiImage: photo).resizable().frame(width: size.width, height: size.height)
            HoldOutline.path(hold, in: size).stroke(.white, lineWidth: 2).frame(width: size.width, height: size.height)
        }
        .offset(offset)
        .frame(width: side, height: side, alignment: .topLeading)
        .clipShape(.rect(cornerRadius: BWRadius.small))
        .accessibilityHidden(true)
    }
}
