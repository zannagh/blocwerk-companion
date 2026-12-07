import SceneKit
import SwiftUI

/// The 3D picture inside the round magnifier: the mesh, transparent where it has nothing (the photo shows there), and
/// the boulder's marks projected with the same camera, redrawn with every tilt.
struct ScanLensPicture: View {
    let session: ScanLensSession
    let size: CGFloat

    var body: some View {
        ZStack {
            ScanLensSceneView(scene: session.scene)
            Canvas { context, _ in
                _ = session.version
                for mark in session.marks {
                    var path = Path()
                    for ring in mark.rings {
                        var open = false
                        for point in ring {
                            guard let at = session.scene.project(point, size: size) else {
                                open = false
                                continue
                            }
                            if open {
                                path.addLine(to: at)
                            } else {
                                path.move(to: at)
                                open = true
                            }
                        }
                        path.closeSubpath()
                    }
                    HoldShine.stroke(path, colour: mark.colour, plain: mark.plain, in: &context)
                }
            }
        }
        .frame(width: size, height: size)
        .allowsHitTesting(false)
    }
}
