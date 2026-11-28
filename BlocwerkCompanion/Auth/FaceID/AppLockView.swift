import SwiftUI

/// What covers the app while it is locked (and, with the lock on, while it is in the app switcher): nothing of the
/// app shows. The check is asked for at once; Unlock asks again.
struct AppLockView: View {
    let lock: AppLock

    var body: some View {
        VStack(spacing: BWSpace.xxl) {
            BWBrandMark(size: 72)
            Text("Blocwerk is locked")
                .bwFont(.sectionTitle)
                .foregroundStyle(.bwTextHeading)
            if let failure = lock.failure {
                BWNotice(text: failure, kind: .warning)
            }
            Button {
                Task { await lock.unlock() }
            } label: {
                Label("Unlock", systemImage: "faceid")
            }
            .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
            .disabled(lock.isChecking)
        }
        .padding(BWSpace.xxxl)
        .frame(maxWidth: 420)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.bwBg)
        .task(id: lock.isActive && lock.isLocked) {
            if lock.isActive, lock.isLocked {
                await lock.unlock()
            }
        }
    }
}
