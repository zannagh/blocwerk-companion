import Foundation
import Testing
import UIKit
@testable import Blocwerk

@MainActor
struct ThemeTests {
    @Test(arguments: [BWTextStyle.pageTitle, .body, .tabLabel])
    func usesTheBundledFonts(style: BWTextStyle) {
        let traits = UITraitCollection(preferredContentSizeCategory: .large)
        let font = BWFontFactory.font(for: style, traits: traits)
        #expect(font.familyName == style.face.family)
        #expect(abs(font.pointSize - style.size) < 0.5)
    }

    @Test func variableWeightChangesTheGlyphs() {
        func width(weight: CGFloat) -> CGFloat {
            let style = BWTextStyle(face: .manrope, size: 40, weight: weight)
            let font = BWFontFactory.font(for: style)
            return ("Blocwerk" as NSString).size(withAttributes: [.font: font]).width
        }
        #expect(width(weight: 700) > width(weight: 400))
    }

    @Test func coloursFollowTheTheme() {
        let colour = BWDynamicColor(light: 0xFFFFFF, dark: 0x000000).uiColor
        var red: CGFloat = 0
        colour.resolvedColor(with: UITraitCollection(userInterfaceStyle: .light))
            .getRed(&red, green: nil, blue: nil, alpha: nil)
        #expect(abs(red - 1) < 0.001)
        colour.resolvedColor(with: UITraitCollection(userInterfaceStyle: .dark))
            .getRed(&red, green: nil, blue: nil, alpha: nil)
        #expect(abs(red) < 0.001)
    }

    @Test func shipsTheBrandMark() {
        #expect(UIImage(named: "BrandMark") != nil)
    }

    @Test(arguments: FontLicence.all)
    func shipsTheFontLicences(licence: FontLicence) {
        #expect(licence.text?.contains("SIL Open Font License") == true)
    }

    @Test func showsTheWebAppsTabs() {
        #expect(AppTab.allCases == [.session, .logging, .walls, .activity, .tools, .profile])
    }

    @Test func remembersTheTheme() throws {
        let suite = "tests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }

        let settings = AppSettings(defaults: defaults)
        #expect(settings.appearance == .system)
        settings.setAppearance(.dark)
        #expect(AppSettings(defaults: defaults).appearance == .dark)
    }
}
