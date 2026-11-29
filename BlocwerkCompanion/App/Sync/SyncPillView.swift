import SwiftUI

/// The connection and sync pill: one line while all is in order or passing, and, when it has something to act on, a
/// panel with the sentence, the refused actions and Sign in, Retry now and Dismiss.
struct SyncPillView: View {
    let state: SyncPillState
    @Binding var isExpanded: Bool
    let signIn: () -> Void
    let retry: () -> Void
    let dismiss: () -> Void

    var body: some View {
        VStack(alignment: .trailing, spacing: BWSpace.m) {
            if isExpanded, state.isOpenable {
                panel
            }
            pill
        }
        .padding(.horizontal, BWSpace.xxl)
        .padding(.bottom, BWSpace.l)
        .animation(.easeOut(duration: 0.2), value: isExpanded)
        .animation(.easeOut(duration: 0.2), value: state)
    }

    private var pill: some View {
        Button {
            if state.isOpenable {
                isExpanded.toggle()
            }
        } label: {
            HStack(spacing: BWSpace.m) {
                Text(state.label).bwFont(.small).fontWeight(.semibold)
                if state.badge > 0 {
                    Text("\(state.badge)")
                        .bwFont(.small)
                        .fontWeight(.bold)
                        .foregroundStyle(.bwOnAccent)
                        .padding(.horizontal, BWSpace.m)
                        .background(Color.bwDangerText, in: .capsule)
                }
                if state.isOpenable {
                    Image(systemName: isExpanded ? "chevron.down" : "chevron.up").font(.system(size: 10, weight: .bold))
                }
            }
            .foregroundStyle(state.tone.foreground)
            .padding(.vertical, BWSpace.m)
            .padding(.horizontal, BWSpace.xl)
            .background(state.tone.background, in: .capsule)
            .overlay { Capsule().strokeBorder(state.tone.foreground.opacity(0.3)) }
            .bwShadow(.md)
            .frame(minHeight: 44)
            .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(state.label)
        .accessibilityHint(state.isOpenable ? "Shows details" : "")
        .accessibilityAddTraits(.updatesFrequently)
    }

    private var panel: some View {
        VStack(alignment: .leading, spacing: BWSpace.l) {
            Text(state.detail).bwFont(.small).foregroundStyle(.bwText)
            ForEach(state.errors, id: \.self) { error in
                Text(error).bwFont(.small).foregroundStyle(.bwDangerText)
            }
            HStack(spacing: BWSpace.l) {
                if state.showsSignIn {
                    Button("Sign in", action: signIn).buttonStyle(BWPrimaryButtonStyle(compact: true))
                }
                Button("Retry now", action: retry).buttonStyle(BWSecondaryButtonStyle(compact: true))
                if state.showsDismiss {
                    Button("Dismiss", action: dismiss).buttonStyle(BWSecondaryButtonStyle(compact: true))
                }
            }
        }
        .padding(BWSpace.xl)
        .frame(maxWidth: 360, alignment: .leading)
        .background(.bwBgSurface, in: .rect(cornerRadius: BWRadius.md))
        .overlay { RoundedRectangle(cornerRadius: BWRadius.md).strokeBorder(.bwBorder) }
        .bwShadow(.md)
    }
}
