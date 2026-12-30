import SwiftUI

/// The ways on from the end of a recognition; each place has its own.
struct RecognitionWays {
    struct Way {
        let title: String
        /// May have to read something first: its button shows that.
        let action: @MainActor () async -> Void
    }

    /// Once holds were found.
    let goOn: Way
    /// Once none was found.
    var anotherPhoto: Way?
    let withoutHolds: Way
}

/// The words under the photo: what is being done, how far it is, and at the end what to do next.
struct RecognitionStatusCard: View {
    let model: RecognitionLiveModel
    let ways: RecognitionWays

    @Environment(\.dynamicTypeSize) private var typeSize
    /// The way that was chosen, while it still reads what it needs.
    @State private var going: String?

    private var words: RecognitionWords { model.words }

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            HStack(spacing: BWSpace.s) {
                ForEach(Array(words.bars.enumerated()), id: \.offset) { _, share in
                    RecognitionBar(share: share, isDone: words.kind == .done)
                }
            }
            .accessibilityHidden(true)
            line
            actions
        }
        .padding(BWSpace.l)
        .background(.bwBgSurface, in: .rect(cornerRadius: BWRadius.card))
        .overlay { RoundedRectangle(cornerRadius: BWRadius.card).strokeBorder(.bwBorder) }
    }

    private var line: some View {
        let isLarge = typeSize.isAccessibilitySize
        let layout = isLarge
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: BWSpace.s))
            : AnyLayout(HStackLayout(alignment: .center, spacing: BWSpace.m))
        return layout {
            Image(systemName: symbol)
                .font(.title3.weight(.semibold))
                .foregroundStyle(tint)
                .frame(minWidth: 28)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: BWSpace.xs) {
                Text(words.title).bwFont(.sectionTitle).foregroundStyle(.bwTextHeading)
                    .accessibilityAddTraits(.isHeader)
                if !words.more.isEmpty {
                    Text(words.more).bwFont(.small).foregroundStyle(.bwTextSecondary)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            if !isLarge {
                Spacer(minLength: 0)
            }
            if let count = words.count {
                HStack(alignment: .firstTextBaseline, spacing: BWSpace.xs) {
                    Text("\(count.number)").bwFont(.sectionTitle).monospacedDigit().foregroundStyle(.bwTextHeading)
                    Text(count.of).bwFont(.small).monospacedDigit().foregroundStyle(.bwTextSecondary)
                }
                .lineLimit(1)
                .fixedSize()
                .accessibilityElement(children: .combine)
            }
        }
    }

    @ViewBuilder
    private var actions: some View {
        switch words.kind {
        case .done:
            button(ways.goOn).buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
        case .nothing:
            // Beside each other where both titles have room.
            ViewThatFits(in: .horizontal) {
                HStack(spacing: BWSpace.m) { nothingFound }
                VStack(spacing: BWSpace.m) { nothingFound }
            }
        default:
            EmptyView()
        }
    }

    @ViewBuilder
    private var nothingFound: some View {
        if let another = ways.anotherPhoto {
            button(another).buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
        }
        button(ways.withoutHolds).buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
    }

    private func button(_ way: RecognitionWays.Way) -> some View {
        Button {
            going = way.title
            Task {
                await way.action()
                going = nil
            }
        } label: {
            HStack(spacing: BWSpace.s) {
                if going == way.title {
                    ProgressView().tint(.primary)
                }
                Text(way.title)
            }
        }
        .disabled(going != nil)
        .accessibilityValue(going == way.title ? "Loading" : "")
    }

    private var symbol: String {
        switch words.kind {
        case .finding: "viewfinder"
        case .outlining: "lasso"
        case .pulling: "arrow.down"
        case .saving: "tray.and.arrow.down"
        case .done: "checkmark"
        case .nothing, .lost, .failed: "exclamationmark.triangle"
        }
    }

    private var tint: Color {
        switch words.kind {
        case .done: .bwSuccessText
        case .nothing, .lost, .failed: .bwWarningText
        default: .bwAccent
        }
    }
}

/// How far one part is; without a share a piece runs through it, or stands in it with Reduce Motion.
private struct RecognitionBar: View {
    let share: Double?
    let isDone: Bool

    var body: some View {
        GeometryReader { proxy in
            if let share {
                Capsule()
                    .fill(isDone ? Color.bwSuccessText : .bwAccent)
                    .frame(width: proxy.size.width * share)
                    .animation(.default, value: share)
            } else {
                RecognitionOpenBar(width: proxy.size.width)
            }
        }
        .frame(height: 4)
        .background(.bwBorder, in: .capsule)
        .clipShape(.capsule)
    }
}

/// Under way, and nobody knows how far. A view of its own, so that its endless motion ends with it.
private struct RecognitionOpenBar: View {
    let width: CGFloat

    @Environment(\.accessibilityReduceMotion) private var reducesMotion
    @State private var isAcross = false

    var body: some View {
        Capsule()
            .fill(.bwAccent)
            .frame(width: width * 0.35)
            .offset(x: isAcross ? width * 0.65 : 0)
            .onAppear {
                if !reducesMotion {
                    withAnimation(.easeInOut(duration: 1.1).repeatForever()) { isAcross = true }
                }
            }
    }
}
