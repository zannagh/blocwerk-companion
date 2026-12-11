import Foundation

/// What the "Create Wall" form holds, checked as the server checks it: a name of 1 to 256 characters, a description
/// of at most 1024 and an angle of 0 to 90. Lengths count UTF-16 units, as the server does.
struct WallCreateForm: Equatable, Sendable {
    static let nameLimit = 256
    static let descriptionLimit = 1024

    var name = ""
    var description = ""
    var angle = 0

    var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var trimmedDescription: String {
        description.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Why the form cannot be sent yet, or nil.
    var problem: String? {
        if trimmedName.isEmpty {
            return "Give the wall a name."
        }
        if trimmedName.utf16.count > Self.nameLimit {
            return "The name can be at most \(Self.nameLimit) characters."
        }
        if trimmedDescription.utf16.count > Self.descriptionLimit {
            return "The description can be at most \(Self.descriptionLimit) characters."
        }
        return nil
    }

    var clampedAngle: Int {
        min(max(angle, WallAngleLabel.range.lowerBound), WallAngleLabel.range.upperBound)
    }

    /// The angle and the web's word for it: "30° gentle overhang".
    var angleText: String {
        "\(clampedAngle)° \(WallAngleLabel.text(clampedAngle))"
    }

    func request(id: UUID) -> WallCreateRequest {
        WallCreateRequest(
            clientRequestId: id, name: trimmedName,
            description: trimmedDescription.isEmpty ? nil : trimmedDescription, angle: clampedAngle)
    }
}
