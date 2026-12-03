import Foundation
import Vision

/// Compares photos with Vision's image feature print, on this iPhone.
struct VisionPanelImageMatcher: PanelImageMatching {
    @concurrent
    func distances(from photo: URL, to references: [PanelCell: Data]) async -> [PanelCell: Double] {
        let request = GenerateImageFeaturePrintRequest()
        guard let print = try? await request.perform(on: photo) else {
            return [:]
        }
        var found: [PanelCell: Double] = [:]
        for (cell, data) in references {
            if let other = try? await request.perform(on: data), let distance = try? print.distance(to: other) {
                found[cell] = distance
            }
        }
        return found
    }
}
