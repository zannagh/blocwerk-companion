import Foundation
import Synchronization
import Testing
import UIKit
@testable import Blocwerk

@MainActor
struct UploadAnswerTests {
    @Test func everyAnswerHasItsOwnSentence() {
        func state(_ status: Int, _ body: String? = nil, video: Bool = true, after: Int? = nil) -> UploadState {
            UploadError.state(status: status, body: body.map { Data($0.utf8) }, retryAfter: after, isVideo: video)
        }
        #expect(state(409, #"{"message":"Beta video quota reached: 9.8 GB of 10 GB used in the last 30 days.","permanent":true}"#)
            == .failed(message: "Beta video quota reached: 9.8 GB of 10 GB used in the last 30 days.", permanent: true))
        #expect(state(409, #"{"message":"in progress","permanent":false}"#)
            == .failed(message: "This upload is still being received. Try again in a few minutes.", permanent: false))
        #expect(state(413) == .failed(message: "This clip is over 1 GiB. Trim or compress it and add it again.", permanent: true))
        #expect(state(413, video: false) == .failed(message: "This photo is over 20 MB.", permanent: true))
        #expect(state(415, video: false) == .failed(message: "Only JPEG, PNG or WebP photos can be added.", permanent: true))
        #expect(state(403, video: false) == .failed(message: "Only the wall's admins can add photos.", permanent: true))
        let terms = #"{"message":"Agree to the community rules to post.","code":"terms-not-accepted"}"#
        #expect(state(403, terms) == UploadError.needsTerms)
        #expect(UploadError.needsTerms == .failed(
            message: "Agree to the community rules to add this. Your file is kept; then try again.", permanent: false))
        #expect(state(404) == .failed(message: "This wall or boulder is not available to you.", permanent: true))
        #expect(state(401) == .failed(message: "You were signed out. Sign in and try again; the file is kept.", permanent: false))
        #expect(state(429, after: 30) == .failed(message: "Too many uploads. Try again in 30 seconds.", permanent: false))
        #expect(state(400, #"{"message":"Only video files can be uploaded as beta.","permanent":true}"#)
            == .failed(message: "Only video files can be uploaded as beta.", permanent: true))
        #expect(state(500) == .failed(message: "The upload did not go through. Check your connection and try again.", permanent: false))
    }
}
