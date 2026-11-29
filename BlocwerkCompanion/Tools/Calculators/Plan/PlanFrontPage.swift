import SwiftUI

/// The first sheet of a cutting plan (A4 landscape): the assembled drawing, the key dimensions and the pieces.
struct PlanFrontPage: View {
    let content: CuttingPlanContent

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(content.title).font(.system(size: 20, weight: .bold))
            Text("Assembled overview — check every dimension before cutting.")
                .font(.system(size: 10))
                .foregroundStyle(.gray)
            HStack(alignment: .top, spacing: 24) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(content.caption).font(.system(size: 9)).foregroundStyle(.gray)
                    content.assembly
                        .padding(8)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .overlay { Rectangle().strokeBorder(Color.gray.opacity(0.5), lineWidth: 0.5) }
                }
                .frame(width: PlanSheet.width * 0.58)
                column
            }
            .padding(.top, 14)
        }
        .padding(PlanSheet.margin)
        .frame(width: PlanSheet.width, height: PlanSheet.height, alignment: .topLeading)
        .background(.white)
        .foregroundStyle(.black)
        .environment(\.colorScheme, .light)
    }

    private var column: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Key dimensions").font(.system(size: 12, weight: .bold))
            ForEach(content.summary.indices, id: \.self) { index in
                row(content.summary[index].label, content.summary[index].value)
            }
            Text("Pieces").font(.system(size: 12, weight: .bold)).padding(.top, 10)
            ForEach(content.pieces.indices, id: \.self) { index in
                row(content.pieces[index].piece.name, "×\(content.pieces[index].count)")
            }
            Spacer(minLength: 0)
            Text("Wood thickness \(GeometryMath.one(content.thickness)) mm").font(.system(size: 9)).foregroundStyle(.gray)
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
    }

    private func row(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label).foregroundStyle(.gray)
            Spacer()
            Text(value)
        }
        .font(.system(size: 10))
    }
}
