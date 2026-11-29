import SwiftUI

/// One sheet per distinct piece: its outline laid flat with every edge's length and bevel written on it, and the same
/// numbers as a table.
struct PlanPiecePage: View {
    let piece: CutPiece
    let count: Int
    let thickness: Double
    let bevelLabel: String
    let number: Int
    let total: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Text(count > 1 ? "\(piece.name)  (×\(count))" : piece.name).font(.system(size: 18, weight: .bold))
                Spacer()
                Text("Sheet \(number)/\(total)").font(.system(size: 10)).foregroundStyle(.gray)
            }
            Text("Wood thickness \(GeometryMath.one(thickness)) mm").font(.system(size: 10)).foregroundStyle(.gray)
            HStack(alignment: .top, spacing: 24) {
                PieceDiagram(piece: piece, maxSide: 430)
                    .frame(width: 430, height: 430)
                    .overlay { Rectangle().strokeBorder(Color.gray.opacity(0.5), lineWidth: 0.5) }
                table
            }
            .padding(.top, 14)
            Spacer(minLength: 0)
        }
        .padding(PlanSheet.margin)
        .frame(width: PlanSheet.width, height: PlanSheet.height, alignment: .topLeading)
        .background(.white)
        .foregroundStyle(.black)
        .environment(\.colorScheme, .light)
    }

    private var table: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Edges").font(.system(size: 12, weight: .bold))
            ForEach(piece.lengths.indices, id: \.self) { index in
                HStack {
                    Text("Edge \(index + 1)").foregroundStyle(.gray)
                    Spacer()
                    Text("\(GeometryMath.one(piece.lengths[index])) mm · \(bevelLabel) \(GeometryMath.one(piece.bevels[index]))°")
                        .monospacedDigit()
                }
                .font(.system(size: 10))
            }
            Text("The outline is drawn to fit the sheet, not to scale. Cut to the lengths and angles.")
                .font(.system(size: 9))
                .foregroundStyle(.gray)
                .padding(.top, 8)
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
    }
}
