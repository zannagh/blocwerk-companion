import Foundation

extension APIGymService {
    func day(_ day: CalendarDay, of gymId: UUID) async throws -> GymDay? {
        try await client.getOptional(GymPaths.day(day, of: gymId))
    }
}

extension GymPaths {
    static func day(_ day: CalendarDay, of gymId: UUID) -> String {
        "\(gym(gymId))/day?day=\(day.text)"
    }
}
