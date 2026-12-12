import XCTest

@MainActor
final class PreviewUITests: XCTestCase {
  private let app = XCUIApplication()

  private func visible(_ element: XCUIElement) {
    XCTAssertTrue(element.waitForExistence(timeout: 12))
    XCTAssertTrue(element.wait(for: \.isHittable, toEqual: true, timeout: 5))
  }

  private func capture(_ name: String, showing element: XCUIElement) throws {
    visible(element)
    XCTAssertEqual(app.state, .runningForeground)
    // The host removes this request only after simctl has finished reading the display.
    let request = URL.documentsDirectory.appending(path: "preview-request.txt")
    try name.write(to: request, atomically: true, encoding: .utf8)
    let deadline = Date.now.addingTimeInterval(90)
    while FileManager.default.fileExists(atPath: request.path) {
      guard Date.now < deadline else { return XCTFail("Capture timed out for \(name)") }
      RunLoop.current.run(until: Date.now.addingTimeInterval(0.1))
    }
  }

  func testPlannerScreens() throws {
    continueAfterFailure = false
    app.launch()
    let manage = app.buttons["Manage tasks and availability"]
    try capture("01-planner", showing: manage)
    manage.tap()
    try capture("02-edit-inputs", showing: app.buttons["Add course"])
    app.buttons["Add course"].tap()
    app.buttons["New course"].firstMatch.tap()
    try capture("03-course-management", showing: app.textFields["Course name"].firstMatch)
    app.buttons["New course"].firstMatch.tap()
    app.buttons["Add task"].tap()
    app.buttons["New assignment"].firstMatch.tap()
    try capture("04-task-management", showing: app.textFields["Task title"].firstMatch)
    app.buttons["New assignment"].firstMatch.tap()
    app.buttons["Add study window"].tap()
    let window = app.buttons.matching(NSPredicate(format: "label CONTAINS '18:00'")).firstMatch
    visible(window)
    window.tap()
    app.swipeUp()
    let start = app.steppers["Start: 18:00"]
    XCTAssertTrue(start.waitForExistence(timeout: 10))
    try capture("05-study-availability", showing: start.buttons.firstMatch)
    app.buttons["Cancel"].tap()
    let generate = app.buttons["Generate 14-day preview"]
    visible(generate)
    generate.tap()
    visible(app.buttons["Discard preview"])
    let metric = app.cells.containing(.staticText, identifier: "Scheduled").firstMatch
    let from = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.72))
    let to = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.52))
    for _ in 0..<2 {
      if metric.exists && metric.frame.midY < app.frame.height * 0.65 { break }
      from.press(forDuration: 0.1, thenDragTo: to, withVelocity: .slow, thenHoldForDuration: 0.3)
    }
    XCTAssertTrue(app.staticTexts["Scheduled"].waitForExistence(timeout: 10))
    XCTAssertTrue(app.frame.insetBy(dx: 0, dy: 100).contains(app.staticTexts["Scheduled"].frame))
    try capture("06-feasibility-report", showing: metric)
    app.tabBars.buttons["What-if"].tap()
    try capture("07-what-if", showing: app.buttons["Create scenario"])
    app.tabBars.buttons["Settings"].tap()
    try capture("08-settings", showing: app.navigationBars["Settings"])
  }
}
