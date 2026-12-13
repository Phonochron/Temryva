import XCTest

@MainActor
final class PreviewUITests: XCTestCase {
  private let app = XCUIApplication()
  private var scheduledMetric: XCUIElement {
    app.descendants(matching: .any).matching(identifier: "report-scheduled-minutes").firstMatch
  }

  private func visible(_ element: XCUIElement) {
    XCTAssertTrue(element.waitForExistence(timeout: 12))
    XCTAssertTrue(element.wait(for: \.isHittable, toEqual: true, timeout: 5))
  }

  private func reveal(_ element: XCUIElement, upward: Bool) {
    for _ in 0..<4 where !element.isHittable {
      if upward { app.swipeUp() } else { app.swipeDown() }
    }
    visible(element)
  }

  private func capture(_ name: String, showing element: XCUIElement) throws {
    visible(element)
    try requestCapture(name)
  }

  private func captureReport(_ name: String, status: String, scheduledMinutes: Int? = nil) throws {
    let label = app.staticTexts[status].firstMatch
    let metric = scheduledMetric
    let viewport = app.frame.insetBy(dx: 0, dy: 100)
    let middle = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6))
    let up = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.43))
    let down = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.77))
    for _ in 0..<4 {
      if label.exists && viewport.contains(label.frame),
        scheduledMinutes == nil || (metric.exists && viewport.contains(metric.frame)) { break }
      let target = label.exists && label.frame.midY < viewport.minY ? down : up
      middle.press(forDuration: 0.1, thenDragTo: target, withVelocity: .slow, thenHoldForDuration: 0.3)
    }
    XCTAssertTrue(label.exists)
    XCTAssertTrue(viewport.contains(label.frame), "Inspect the status before capturing \(name)")
    if let scheduledMinutes {
      XCTAssertTrue(metric.exists && viewport.contains(metric.frame),
                    "Inspect the scheduled duration before capturing \(name)")
      XCTAssertEqual(metric.value as? String, "\(scheduledMinutes) min")
    }
    try requestCapture(name)
  }

  private func requestCapture(_ name: String) throws {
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
    reveal(generate, upward: true)
    generate.tap()
    reveal(app.buttons["Discard preview"], upward: true)
    try captureReport("06-feasibility-report", status: "No tasks to schedule.", scheduledMinutes: 0)
    app.tabBars.buttons["What-if"].tap()
    try capture("07-what-if", showing: app.buttons["Create scenario"])
    app.tabBars.buttons["Settings"].tap()
    try capture("08-settings", showing: app.navigationBars["Settings"])

    app.tabBars.buttons["Planner"].tap()
    reveal(manage, upward: false)
    manage.tap()
    visible(app.buttons["Add course"])
    app.buttons["Add course"].tap()
    visible(app.buttons["Add task"])
    app.buttons["Add task"].tap()
    app.buttons["Save"].tap()
    try capture("09-saved-workload", showing: manage)
    reveal(generate, upward: true)
    generate.tap()
    let approve = app.buttons["Approve this plan"]
    reveal(approve, upward: true)
    try captureReport("11-over-capacity-preview", status: "Over Capacity")
    reveal(approve, upward: false)
    approve.tap()
    XCTAssertTrue(app.buttons["Approve this plan"].waitForNonExistence(timeout: 10))
    reveal(generate, upward: false)
    generate.tap()
    reveal(app.buttons["Discard preview"], upward: true)
    app.buttons["Discard preview"].tap()
    app.terminate()
    app.launch()
    visible(manage)
    try captureReport("12-approved-schedule", status: "Over Capacity")

    app.tabBars.buttons["What-if"].tap()
    let create = app.buttons["Create scenario"]
    visible(create)
    create.tap()
    let available = app.cells.containing(.staticText, identifier: "Available minutes").firstMatch
    try capture("10-scenario-comparison", showing: available)
    let discard = app.buttons["Discard scenario"]
    for _ in 0..<3 where !discard.isHittable { app.swipeUp() }
    visible(discard)
    discard.tap()
    visible(create)
    create.tap()
    let edit = app.buttons["Edit scenario"]
    for _ in 0..<3 where !edit.isHittable { app.swipeUp() }
    visible(edit)
    edit.tap()
    let task = app.buttons["New assignment"].firstMatch
    visible(task)
    task.tap()
    let complete = app.buttons["Mark complete"]
    for _ in 0..<3 where !complete.isHittable { app.swipeUp() }
    visible(complete)
    complete.tap()
    app.buttons["Save"].tap()
    let apply = app.buttons["Apply scenario"]
    reveal(apply, upward: true)
    apply.tap()
    visible(create)
    app.terminate()
    app.launch()
    visible(manage)
    let emptyStatus = app.staticTexts["No tasks to schedule."].firstMatch
    for _ in 0..<3 where !emptyStatus.exists { app.swipeUp() }
    XCTAssertTrue(emptyStatus.waitForExistence(timeout: 10))

    try verifyWorkloadEdits(manage: manage)
    try verifyLargeTypePlanner()
  }

  private func verifyLargeTypePlanner() throws {
    app.terminate()
    app.launchArguments += [
      "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL",
    ]
    app.launch()
    let heading = app.staticTexts["field-notes-accessibility-heading"].firstMatch
    XCTAssertTrue(heading.waitForExistence(timeout: 12))
    XCTAssertTrue(app.frame.contains(heading.frame))
    try requestCapture("14-large-type-planner")
    let manage = app.buttons["Manage tasks and availability"]
    reveal(manage, upward: true)
    XCTAssertGreaterThanOrEqual(manage.frame.height, 44)
    XCTAssertLessThanOrEqual(manage.frame.maxX, app.frame.maxX)
    try app.performAccessibilityAudit(for: [.textClipped, .sufficientElementDescription])
  }

  private func verifyWorkloadEdits(manage: XCUIElement) throws {
    reveal(manage, upward: false)
    manage.tap()
    let course = app.buttons["New course"].firstMatch
    visible(course)
    course.swipeLeft()
    let delete = app.buttons["Delete"].firstMatch
    visible(delete)
    delete.tap()
    let protected = app.alerts["Unable to save"]
    XCTAssertTrue(protected.staticTexts["Move or delete this course's tasks before deleting the course."]
      .waitForExistence(timeout: 10))
    protected.buttons["OK"].tap()

    visible(course)
    course.tap()
    let courseName = app.textFields["Course name"].firstMatch
    visible(courseName)
    courseName.tap()
    courseName.typeText(" lab")
    app.buttons["Save"].tap()
    visible(manage)
    manage.tap()
    let renamed = app.buttons["New course lab"].firstMatch
    visible(renamed)
    renamed.tap()
    visible(courseName)
    courseName.tap()
    courseName.typeText(" cancelled")
    app.buttons["Cancel"].tap()
    visible(manage)
    manage.tap()
    visible(renamed)
    XCTAssertFalse(app.buttons["New course lab cancelled"].exists)

    let task = app.buttons["New assignment"].firstMatch
    visible(task)
    task.tap()
    let title = app.textFields["Task title"].firstMatch
    visible(title)
    title.tap()
    title.typeText(" revised")
    XCTAssertEqual(title.value as? String, "New assignment revised")
    app.buttons["Save"].tap()
    visible(manage)
    manage.tap()
    let revised = app.buttons["New assignment revised"].firstMatch
    visible(revised)
    revised.tap()
    let remaining = app.textFields["task-remaining-minutes"].firstMatch
    reveal(remaining, upward: true)
    XCTAssertEqual(remaining.value as? String, "0")
    // SwiftUI exposes the entire labeled row as the field. Focus the value at its trailing edge.
    let value = remaining.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.5))
    value.tap()
    // The trailing-edge hit places the insertion point before the existing zero.
    remaining.typeText("3")
    XCTAssertEqual(remaining.value as? String, "30")
    app.buttons["Save"].tap()
    visible(manage)
    manage.tap()
    let addWindow = app.buttons["Add study window"]
    for _ in 0..<3 where !addWindow.isHittable { app.swipeUp() }
    visible(addWindow)
    addWindow.tap()
    let window = app.buttons.matching(NSPredicate(format: "label CONTAINS '18:00'")).firstMatch
    visible(window)
    window.tap()
    let day = app.buttons["availability-weekday"]
    visible(day)
    day.tap()
    // The default task is due tomorrow. Select the next 18:00–20:00 window
    // with room for a 30-minute session before that deadline.
    let calendar = Calendar.current
    let now = Date.now
    let minutes = calendar.component(.hour, from: now) * 60 + calendar.component(.minute, from: now)
    let date = minutes < 19 * 60 + 15
      ? now : try XCTUnwrap(calendar.date(byAdding: .day, value: 1, to: now))
    let weekday = calendar.weekdaySymbols[calendar.component(.weekday, from: date) - 1]
    let option = app.buttons[weekday].firstMatch
    visible(option)
    option.tap()
    app.buttons["Save"].tap()
    let generate = app.buttons["Generate 14-day preview"]
    visible(generate)
    generate.tap()
    try captureReport("13-feasible-schedule", status: "Fully Scheduled", scheduledMinutes: 30)
    let discardPreview = app.buttons["Discard preview"]
    for _ in 0..<3 where !discardPreview.isHittable { app.swipeDown() }
    visible(discardPreview)
    discardPreview.tap()
    for _ in 0..<3 where !manage.isHittable { app.swipeDown() }
    visible(manage)
    manage.tap()
    visible(revised)
    revised.swipeLeft()
    visible(delete)
    delete.tap()
    visible(renamed)
    renamed.swipeLeft()
    visible(delete)
    delete.tap()
    app.buttons["Save"].tap()
    visible(manage)
    app.terminate()
    app.launch()
    visible(manage)
    manage.tap()
    visible(app.buttons["Add course"])
    XCTAssertFalse(renamed.exists)
    XCTAssertFalse(revised.exists)
    XCTAssertFalse(app.buttons["Add task"].isEnabled)
    app.buttons["Cancel"].tap()
  }
}
