import SwiftUI

struct RootView: View {
    @Environment(AppSettings.self) private var settings
    @Environment(InstanceStore.self) private var instances
    @Environment(JoinWallModel.self) private var joinWall
    @Environment(AppLinkModel.self) private var appLinks
    @Environment(UploadCenter.self) private var uploads
    @Environment(ScanUploadCenter.self) private var scanUploads
    @Environment(AppLock.self) private var appLock
    @Environment(\.scenePhase) private var scenePhase
    @State private var hasStarted = false
    @State private var contract = ContractNoticeModel()
    /// The keys are read (after the app lock): a link is handled only then, so a signed-in reader is known as one.
    @State private var keysLoaded = false
    /// A link opened before that, handled once they are.
    @State private var heldLink: URL?
    @Environment(AuthStore.self) private var auth
    @State private var lockWindow: LockWindowPresenter?
    @State private var push = PushCenter.shared

    var body: some View {
        Group {
            // No instance prompt: a fresh install starts on blocwerk.app (`InstanceStore`) and opens on its demo wall.
            MainTabView()
                .environment(\.startupDone, keysLoaded)
        }
        .modifier(HealthSyncRunner())
        .modifier(PushRunner())
        .modifier(ModerationRunner())
        .modifier(UnsentOwnerRunner())
        .tint(.bwAccent)
        .offersAppleLink()
        .asksForTerms()
        .modifier(ContractNoticeModifier())
        .environment(contract)
        .onReceive(NotificationCenter.default.publisher(for: .termsRequired)) { note in
            let owner = note.userInfo?[TermsRefusal.ownerKey] as? UUID
            let partition = note.userInfo?[TermsRefusal.partitionKey] as? String
            let anyOwner = note.userInfo?[TermsRefusal.anyOwnerKey] as? Bool ?? false
            Task { await auth.requireTerms(owner: owner, partition: partition, anyOwner: anyOwner) }
        }
        .onReceive(NotificationCenter.default.publisher(for: .termsAgreed)) { _ in
            MarkQueues.flushAll()
        }
        .onOpenURL(perform: receive)
        .onChange(of: instances.active) { _, active in joinWall.instanceChanged(to: active) }
        // A tapped notification opens its page like a link (held until the app is unlocked and the keys are read). Its
        // instance is looked up here, from the stored list, so a tap that launched the app is not lost.
        .onChange(of: push.tapped, initial: true) { _, tap in
            guard let tap else {
                return
            }
            push.tapped = nil
            let url = NotificationTap.url(path: tap.path, instance: tap.instance, active: instances.active, known: instances.instances)
            if let url {
                receive(url)
            }
        }
        .modifier(AppLinkPresenter(model: appLinks))
        .onChange(of: settings.appearance, initial: true) { _, appearance in
            appearance.apply()
        }
        // With Face ID on, a missing or rejected key is replaced by Sign in with Apple without asking.
        .onChange(of: settings.usesFaceID, initial: true) { _, on in
            instances.auth.automaticAppleSignIn = on
        }
        .onChange(of: scenePhase) { _, phase in
            appLock.scenePhaseChanged(phase)
            // A scan upload the system stopped while the app was away goes on (and commits) once it is open again.
            if phase == .active, hasStarted, !appLock.isLocked {
                scanUploads.reconcile(client: instances.client, reader: auth.markReader)
            }
        }
        // Nothing of the app shows while it is locked, nor in the app switcher once the lock is on: the lock lives in a
        // window above every sheet and cover.
        // Signed out, another key or another instance: scan uploads stop, with their background tasks (whose requests
        // carry the old key), and those of the new instance go on with the new key.
        .onChange(of: clientIdentity) {
            if hasStarted {
                let (client, reader) = (instances.client, auth.markReader)
                Task { await scanUploads.clientChanged(client, reader: reader) }
            }
        }
        // Unlocked after the app came back locked: scan uploads go on now, not only at the next return.
        .onChange(of: appLock.isLocked) { _, locked in
            if !locked, hasStarted {
                scanUploads.reconcile(client: instances.client, reader: auth.markReader)
            }
        }
        .onChange(of: appLock.showsCover, initial: true) {
            refreshLockWindow()
        }
        // The keys are read only once the lock is open (a key behind Face ID is read with the check that opened it).
        .task(id: appLock.isLocked) {
            guard !appLock.isLocked, !hasStarted else {
                return
            }
            hasStarted = true
            if let stub = DebugLaunch.authStub {
                instances.auth.useStub(stub, instance: instances.active)
            } else {
                await instances.start()
            }
            keysLoaded = true
            if let link = heldLink ?? DebugLaunch.openLink {
                heldLink = nil
                open(link)
                if DebugLaunch.opensLinkAgain {
                    try? await Task.sleep(for: .seconds(8))
                    open(link)
                }
            }
            // A background upload that ended while the app was away, or was cut short, is settled now.
            if DebugLaunch.uploadSamples.isEmpty, DebugLaunch.scanSample == nil {
                await uploads.reconcile()
                await scanUploads.start(client: instances.client, reader: auth.markReader)
            }
        }
    }

    /// A link opened in the app (a universal link or the app's own scheme). At a cold start it waits until the app is
    /// unlocked and the keys are read.
    private func receive(_ url: URL) {
        if keysLoaded {
            open(url)
        } else {
            heldLink = url
        }
    }

    /// A wall, a visitor link or a page of a known instance, else an invite.
    private func open(_ url: URL) {
        if !appLinks.receive(url, active: instances.active, known: instances.instances, signedIn: auth.state.isSignedIn) {
            joinWall.receive(url, active: instances.active, known: instances.instances, signedIn: auth.state.isSignedIn)
        }
    }

    /// The active instance and the key signed in there.
    private var clientIdentity: String {
        guard auth.state.isSignedIn, let client = instances.client else {
            return ""
        }
        return "\(client.baseURL.absoluteString) \(auth.panelPhotoOwner.keyTag)"
    }

    private func refreshLockWindow() {
        if lockWindow == nil {
            lockWindow = LockWindowPresenter(lock: appLock, style: { settings.appearance.interfaceStyle })
        }
        lockWindow?.refresh()
    }
}
