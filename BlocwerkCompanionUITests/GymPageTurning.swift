import XCTest

extension XCUIApplication {
    /// Turns a gym's page to one of its pages by the name above them.
    @MainActor
    func turnGym(to page: String, file: StaticString = #filePath, line: UInt = #line) {
        let name = buttons["gym-page-\(page.lowercased())"]
        XCTAssertTrue(name.waitForExistence(timeout: 20), "the gym's pages did not come up", file: file, line: line)
        name.tap()
        XCTAssertTrue(
            name.wait(for: \.isSelected, toEqual: true, timeout: 5), "\(page) did not come up", file: file, line: line)
        // The page glides in.
        RunLoop.current.run(until: Date().addingTimeInterval(0.6))
    }
}
