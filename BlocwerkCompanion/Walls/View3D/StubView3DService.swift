import Foundation

/// The 3D view for fixtures and debug builds: every wall has one, and the viewer is a small local page standing in
/// for the instance's, so the screen can be built and looked at before the server's route exists.
struct StubView3DService: View3DService {
    var status = View3DStatus.ok

    func status(_ wallId: UUID) async throws -> View3DStatus {
        status
    }

    func session(_ wallId: UUID, boulderId: UUID?) async throws -> View3DSession {
        guard status == .ok else {
            throw View3DError.unavailable(status)
        }
        let html = Self.page(boulder: boulderId != nil)
        let encoded = Data(html.utf8).base64EncodedString()
        return View3DSession(url: URL(string: "data:text/html;base64,\(encoded)")!, expiresAt: nil)
    }

    private static func page(boulder: Bool) -> String {
        let caption = boulder ? "The boulder's holds in 3D" : "The wall in 3D"
        return """
        <!doctype html><html><head><meta name="viewport" content="width=device-width,initial-scale=1">
        <style>
        :root{color-scheme:light dark}
        body{margin:0;height:100vh;display:grid;place-items:center;font:15px -apple-system,sans-serif;
        background:#f4f2ee;color:#1a1b2e}
        @media (prefers-color-scheme:dark){body{background:#1a1b2e;color:#e8e6f0}}
        .s{perspective:600px}.c{width:120px;height:160px;margin:auto;transform:rotateX(-18deg) rotateY(32deg);
        transform-style:preserve-3d;animation:r 9s linear infinite}
        .f{position:absolute;inset:0;border:2px solid #ff5a7a;background:rgba(255,90,122,.12)}
        .f:nth-child(2){transform:translateZ(-60px) rotateX(24deg)}
        @keyframes r{to{transform:rotateX(-18deg) rotateY(392deg)}}
        p{text-align:center;opacity:.8}
        </style></head><body><div><div class="s"><div class="c"><div class="f"></div><div class="f"></div></div></div>
        <p>\(caption)<br>(stub viewer)</p></div></body></html>
        """
    }
}
