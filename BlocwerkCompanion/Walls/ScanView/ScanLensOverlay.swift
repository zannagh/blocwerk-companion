import SwiftUI
import simd

/// The photo magnifier turned 3D where the wall has a scan mesh (the web's `scan-lens-hook.js`). The photo lens opens
/// at once; once the finger rests 200 ms the 3D picture of the same spot fades in over it, and from then on moving
/// the finger tilts it (held at the scene's limit however far it goes) while the lens stays put, until the finger
/// lifts. The photo's marks go only once the 3D picture has faded in, so they never blink.
struct ScanLensOverlay: View {
    let wallId: UUID
    let image: UIImage
    let point: PanelLensPoint
    let shown: CGSize
    let holds: [HoldsDocumentHold]
    let roles: [UUID: HoldRole]?
    let bounds: CGRect
    let dial: Int
    let panel: ScanViewPanel
    let mesh: ScanViewMesh

    @Environment(\.wallDataSource) private var source
    @State private var session: ScanLensSession?
    @State private var held: PanelLensPoint?
    @State private var showsPicture = false
    @State private var hidesPhotoMarks = false
    @State private var lookUp: Task<Void, Never>?
    @State private var latest: PanelLensPoint?

    private static let rest = Duration.milliseconds(200)
    private static let fade = 0.26
    private static let tiltPerPoint = 0.012

    var body: some View {
        let at = held ?? point
        ZStack {
            PanelLens(
                image: image, point: at, shown: shown, holds: holds, roles: roles, bounds: bounds, dial: dial,
                showsMarks: !hidesPhotoMarks)
            if let session, held != nil, let placement = PanelLens.placement(for: at.location, in: bounds) {
                ScanLensPicture(session: session, size: placement.diameter)
                    .clipShape(Circle().inset(by: PanelLens.ring))
                    .opacity(showsPicture ? 1 : 0)
                    .position(placement.center)
                    .accessibilityHidden(true)
            }
        }
        .onChange(of: point, initial: true) { _, now in moved(to: now) }
        .onDisappear {
            lookUp?.cancel()
            ScanLensSessions.release()
        }
    }

    private func moved(to now: PanelLensPoint) {
        latest = now
        if let held {
            let turn = Self.tilt(from: held.location, to: now.location)
            session?.tilt(aroundUp: turn.x, aroundRight: turn.y)
            return
        }
        lookUp?.cancel()
        lookUp = Task {
            try? await Task.sleep(for: Self.rest)
            if !Task.isCancelled {
                await show(at: now)
            }
        }
    }

    /// The tilt (radians around up, around right) for the finger moved from where the 3D picture showed; the scene
    /// holds it at its limit, so a long drag keeps the lens at full tilt rather than leaving it.
    static func tilt(from held: CGPoint, to now: CGPoint) -> SIMD2<Double> {
        SIMD2((now.x - held.x) * tiltPerPoint, (now.y - held.y) * tiltPerPoint)
    }

    private func show(at lens: PanelLensPoint) async {
        if session == nil {
            let wallId = wallId, source = source
            session = ScanLensSessions.session(for: "\(source?.cacheIdentity ?? "")|\(wallId)|\(panel.panelId)|\(panel.photoSha)") {
                ScanLensSession(mesh: mesh, panel: panel) { sha in await ScanViewAPI.file(wallId, sha: sha, source: source) }
            }
        }
        let plan = ScanTilePlan(panel: panel), crop = plan.crop
        let scale = PanelLens.scale(dial: dial, pixelWidth: image.size.width * image.scale, shownWidth: shown.width)
        let span = PanelLens.size / (shown.width * scale) * crop.width * Double(panel.width)
        ScanLensSession.log.info(
            "lens \(scale, privacy: .public)x: photo \(image.size.width * image.scale, privacy: .public) px over \(shown.width, privacy: .public) pt, dial \(dial, privacy: .public)")
        let pixel = SIMD2(
            (crop.minX + lens.fraction.x * crop.width) * Double(panel.width),
            (crop.minY + lens.fraction.y * crop.height) * Double(panel.height))
        let marks = roles.map { ScanLensMarks.marks(holds: holds, roles: $0, panel: panel, crop: crop) } ?? []
        guard let session, await session.show(at: pixel, span: span, marks: marks, current: { latest == lens })
        else {
            return
        }
        held = lens
        withAnimation(.easeOut(duration: Self.fade)) { showsPicture = true }
        if let tilt = DebugLaunch.lensTilt {
            session.tilt(aroundUp: tilt.x, aroundRight: tilt.y)
        }
        try? await Task.sleep(for: .seconds(Self.fade))
        if held == lens {
            hidesPhotoMarks = true
        }
    }
}
