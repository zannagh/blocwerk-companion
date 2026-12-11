#if DEBUG
import Foundation

/// A review as the server writes it (`ReviewJson.Options`: camelCase names and enum values, nulls written), with an item
/// of each kind the deck shows: an unsure match, a hold not found on a boulder, a left-out detection, a new hold and a
/// measured move. For decoding tests and the debug screens.
enum UpdateReviewFixture {
    static let wallId = UUID(uuidString: "5C97D764-DE30-4729-876A-057113711C6A")!
    static let runId = UUID(uuidString: "0B7A3C1E-2D4F-4A6B-8C9D-0E1F2A3B4C5D")!
    static let centre = UUID(uuidString: "11111111-2222-4333-8444-555555555555")!
    static let left = UUID(uuidString: "66666666-7777-4888-9999-AAAAAAAAAAAA")!

    static let json = #"""
    {
      "refreshId": "0b7a3c1e-2d4f-4a6b-8c9d-0e1f2a3b4c5d",
      "sessionId": "9a8b7c6d-5e4f-4a3b-8c2d-1e0f9a8b7c6d",
      "decisionsVersion": "v-41",
      "summaryUpdating": false,
      "panels": [
        { "panelId": "11111111-2222-4333-8444-555555555555", "col": 1, "row": 0, "name": "Centre panel" },
        { "panelId": "66666666-7777-4888-9999-aaaaaaaaaaaa", "col": 0, "row": 0, "name": "Left panel" }
      ],
      "items": [
        { "key": "c-3e4f5a6b-7c8d-4e9f-8a0b-1c2d3e4f5a6b", "group": "unsure", "panelId": "11111111-2222-4333-8444-555555555555",
          "oldHoldId": "aaaaaaaa-0000-4000-8000-000000000001", "stagedHoldId": "bbbbbbbb-0000-4000-8000-000000000001",
          "holdName": "orange", "boulders": ["Sunrise", "Crimp City"], "confidence": 0.41, "reason": null,
          "answers": ["keep", "notSame"], "suggested": "keep", "answer": null, "answeredBy": null, "leavesFinding": true,
          "x": 0.42, "y": 0.31 },
        { "key": "k-aaaaaaaa-0000-4000-8000-000000000002", "group": "notFound", "panelId": "11111111-2222-4333-8444-555555555555",
          "oldHoldId": "aaaaaaaa-0000-4000-8000-000000000002", "stagedHoldId": null, "holdName": null, "boulders": ["Sunrise"],
          "confidence": null, "reason": null, "answers": ["stillThere", "gone"], "suggested": "stillThere", "answer": null,
          "answeredBy": null, "leavesFinding": true, "x": null, "y": null },
        { "key": "d-bbbbbbbb-0000-4000-8000-000000000003", "group": "leftOut", "panelId": "66666666-7777-4888-9999-aaaaaaaaaaaa",
          "oldHoldId": null, "stagedHoldId": "bbbbbbbb-0000-4000-8000-000000000003", "holdName": null, "boulders": [],
          "confidence": 0.93, "reason": "SeenOnNeighbourPanel", "answers": ["leaveOut", "addAsHold"], "suggested": "leaveOut",
          "answer": null, "answeredBy": null, "leavesFinding": true, "x": 0.8, "y": 0.6 },
        { "key": "n-bbbbbbbb-0000-4000-8000-000000000004", "group": "newHold", "panelId": "66666666-7777-4888-9999-aaaaaaaaaaaa",
          "oldHoldId": null, "stagedHoldId": "bbbbbbbb-0000-4000-8000-000000000004", "holdName": null, "boulders": [],
          "confidence": 0.88, "reason": null, "answers": ["keepNew", "notAHold"], "suggested": "keepNew", "answer": "keepNew",
          "answeredBy": "Sam", "leavesFinding": false, "x": 0.2, "y": 0.7 },
        { "key": "m-aaaaaaaa-0000-4000-8000-000000000005", "group": "moved", "panelId": "11111111-2222-4333-8444-555555555555",
          "oldHoldId": "aaaaaaaa-0000-4000-8000-000000000005", "stagedHoldId": null, "holdName": "blue",
          "boulders": ["Crimp City"], "confidence": null, "reason": "38 mm to the left", "answers": ["sameHold", "moved"],
          "suggested": "sameHold", "answer": null, "answeredBy": null, "leavesFinding": false, "x": 0.5, "y": 0.5 }
      ],
      "counts": {
        "open": 3, "toCheck": 4, "answered": 1, "total": 5,
        "groups": [
          { "group": "unsure", "open": 1, "toCheck": 1, "answered": 0, "total": 1 },
          { "group": "notFound", "open": 1, "toCheck": 1, "answered": 0, "total": 1 },
          { "group": "leftOut", "open": 1, "toCheck": 1, "answered": 0, "total": 1 },
          { "group": "newHold", "open": 0, "toCheck": 0, "answered": 1, "total": 1 },
          { "group": "moved", "open": 0, "toCheck": 1, "answered": 0, "total": 1 }
        ]
      }
    }
    """#

    static let summaryJSON = #"""
    {
      "refreshId": "0b7a3c1e-2d4f-4a6b-8c9d-0e1f2a3b4c5d", "status": 4, "canApply": true, "decisionsVersion": "v-41",
      "summary": { "refound": 112, "keptInPlace": 3, "possiblyMoved": 1, "newHolds": 9, "droppedDetections": 4, "removed": 1,
        "overlapLinks": 6, "overlapsLeftOut": 0, "bouldersOnKeptHolds": 2, "panels": ["Centre panel", "Left panel"],
        "decisionsVersion": "v-41", "replacedHolds": 1, "bouldersChanging": 2, "fullRevision": null,
        "movedHolds": [ { "oldHoldId": "aaaaaaaa-0000-4000-8000-000000000006", "newHoldId": "bbbbbbbb-0000-4000-8000-000000000006",
          "holdName": "green", "distanceMm": 41.5, "source": 0, "outcome": 1, "text": "moved 42 mm", "boulders": ["Sunrise"] } ] },
      "picks": [], "steps": [], "error": null, "check3DPending": false
    }
    """#

    /// The fixture decoded (nil only if the string above stops matching the models, which the tests catch).
    static func review() -> UpdateReview? {
        try? DocumentDecoder.decode(UpdateReview.self, from: Data(json.utf8))
    }
}
#endif
