import Testing
@testable import Blocwerk

/// What a failed update says: the instance's sentence, or a plain one in place of a program's error.
struct UpdateReasonTests {
    @Test(arguments: [
        "Wall has no live photo to carry holds over from.",
        "Something went wrong. Please try again.",
        "The photo of the panel above right (3:4) could not be read, e.g. because it is damaged!",
        "Bob's wall: 2 of 3 photos are missing.",
        "The wall's 3D model changed since processing started; process the scan again.",
    ])
    func aSentenceStaysAsItIs(text: String) {
        #expect(UpdateReason.plain(text) == text)
    }

    @Test func aMissingFullStopIsAdded() {
        #expect(UpdateReason.plain("Too dark\n") == "Too dark.")
    }

    @Test func aMissingReasonIsReplaced() {
        for text in [nil, "", " \n "] {
            #expect(UpdateReason.plain(text) == UpdateReason.unknown)
        }
    }

    @Test(arguments: [
        "System.NullReferenceException: Object reference not set to an instance of an object.",
        "Object reference not set to an instance of an object.",
        "Value cannot be null. (Parameter 'photo')",
        "Sequence contains no elements",
        "23505: duplicate key value violates unique constraint",
        "Failed at Blocwerk.Core.Refresh.WallRefreshProcessor",
        "Could not find file '/app/data/walls/1.jpg'.",
        "It broke\n   at Program.Main()",
        #"{"error":"boom"}"#,
        "<html>502 Bad Gateway</html>",
        String(repeating: "Long. ", count: 60),
    ])
    func aProgramsErrorIsReplaced(text: String) {
        #expect(UpdateReason.plain(text) == UpdateReason.unknown)
    }

    @Test func theWallIsAlwaysSaidToBeUnchanged() {
        #expect(UpdateRunCopy.failedText(nil) == "Something went wrong on the instance. The wall is unchanged.")
    }
}
