import SwiftUI

/// A piece of the cutting plan: its name and count, every edge's length and bevel, and the piece drawn flat.
struct PieceCard: View {
    let piece: CutPiece
    var count = 1
    var bevelLabel = "bevel"

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.l) {
            Text(count > 1 ? "\(piece.name) (×\(count))" : piece.name)
                .bwFont(.body)
                .foregroundStyle(.bwTextHeading)
            ForEach(piece.lengths.indices, id: \.self) { index in
                HStack {
                    Text("Edge \(index + 1)").foregroundStyle(.bwTextSecondary)
                    Spacer()
                    Text("\(GeometryMath.one(piece.lengths[index])) mm · \(bevelLabel) \(GeometryMath.one(piece.bevels[index]))°")
                        .monospacedDigit()
                        .foregroundStyle(.bwText)
                }
                .bwFont(.small)
                .accessibilityElement(children: .combine)
            }
            PieceDiagram(piece: piece)
                .frame(maxWidth: .infinity)
        }
        .padding(BWSpace.xl)
        .background(.bwBgSurfaceAlt, in: .rect(cornerRadius: BWRadius.md))
    }
}
