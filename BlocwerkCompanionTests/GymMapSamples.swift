import CoreGraphics
import Foundation
@testable import Blocwerk

/// What the tests of a gym's map share.
enum GymMapSamples {
    static let gym = id("a001")
    static let ground = id("f101")
    static let up = id("f102")
    static let (cave, slab, board, closed) = (id("e001"), id("e002"), id("e003"), id("e004"))
    static let today = CalendarDay(year: 2026, month: 12, day: 23)

    static func id(_ end: String) -> UUID {
        UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000\(end)")!
    }

    static func section(_ id: UUID, _ name: String, _ count: Int = 1, daysAgo: Int? = nil) -> GymSection {
        GymSection(
            id: id, name: name, boulderCount: count, lastSet: daysAgo.map { today.adding(days: -$0) }, holdColors: [])
    }

    static let sections = [section(board, "Board"), section(cave, "Cave", 3, daysAgo: 9), section(slab, "Slab", 1, daysAgo: 2)]

    /// Cave (0,0 to 10,10) and the closed section on the ground, Slab without points upstairs, Board on no floor.
    static let json = """
        {"map":{"floors":[
          {"id":"\(ground)","name":"Ground","width":20,"height":30,"outline":[{"x":0,"y":0},{"x":20,"y":0},{"x":20,"y":30},{"x":0,"y":30}],
           "walls":[{"id":"\(id("b001"))","points":[{"x":12,"y":12},{"x":18,"y":12}]}],
           "sections":[
             {"id":"\(cave)","name":"Cave","points":[{"x":0,"y":0},{"x":10,"y":0},{"x":10,"y":10},{"x":0,"y":10}]},
             {"id":"\(closed)","name":"Old","points":[{"x":10,"y":0},{"x":20,"y":0},{"x":20,"y":10}]}],
           "labels":[{"id":"\(id("b002"))","text":"Bar","x":15,"y":20}]},
          {"id":"\(up)","name":"Up","width":20,"height":20,"outline":null,"walls":[],
           "sections":[{"id":"\(slab)","name":"Slab","points":null}],"labels":[]}]},
         "boulders":[
          \(boulder("d001", cave, #""6A""#, #""red""#, #"{"x":2,"y":2}"#)),
          \(boulder("d002", cave, #""7A""#, #""several""#, #"{"x":15,"y":15}"#)),
          \(boulder("d003", cave, "null", #""mauve""#, "null")),
          \(boulder("d004", slab, #""6B""#, #""blue""#, "null")),
          \(boulder("d005", closed, #""8A""#, #""green""#, #"{"x":18,"y":3}"#))]}
        """

    private static func boulder(_ end: String, _ section: UUID, _ grade: String, _ color: String, _ place: String) -> String {
        """
        {"id":"\(id(end))","sectionId":"\(section)","name":"B","grade":\(grade),"holdColor":\(color),"setOn":null,"place":\(place)}
        """
    }
}
