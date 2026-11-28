import Foundation
import Testing
@testable import Blocwerk

struct PKCETests {
    /// RFC 7636, appendix B.
    @Test func matchesTheRFCExample() {
        let pkce = PKCE(verifier: "dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk")
        #expect(pkce.challenge == "E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM")
    }

    @Test func generatesUnpaddedURLSafeValues() {
        let allowed = CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_")
        for _ in 0..<50 {
            let pkce = PKCE.generate()
            #expect(pkce.verifier.count == 43)
            #expect(pkce.challenge.count == 43)
            #expect(pkce.verifier.unicodeScalars.allSatisfy(allowed.contains))
            #expect(pkce.challenge.unicodeScalars.allSatisfy(allowed.contains))
            #expect(pkce.challenge == PKCE.challenge(for: pkce.verifier))
        }
        #expect(PKCE.generate() != PKCE.generate())
    }

    @Test func keepsDeviceNamesWithinTheServerLimit() {
        #expect(DeviceName.clean("  Alex's iPhone\n") == "Alex's iPhone")
        #expect(DeviceName.clean("   ") == "iPhone")
        let long = DeviceName.clean(String(repeating: "🧗", count: 40))
        #expect(long.utf16.count <= DeviceName.maxLength)
        #expect(long.utf16.count == 64)
    }
}
