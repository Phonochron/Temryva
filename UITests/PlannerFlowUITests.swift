import XCTest

@MainActor
final class PlannerFlowUITests: XCTestCase {
  private let app = XCUIApplication()
  private var scheduledMetric: XCUIElement {
    app.descendants(matching: .any).matching(identifier: "report-scheduled-minutes").firstMatch
  }

  private func visible(_ element: XCUIElement) {
    XCTAssertTrue(element.waitForExistence(timeout: 12))
    let deadline = Date.now.addingTimeInterval(5)
    while Date.now < deadline {
      if element.exists {
        let frame = element.frame
        if !frame.isEmpty && frame.minX.isFinite && frame.minY.isFinite && element.isHittable { return }
      }
      RunLoop.current.run(until: Date.now.addingTimeInterval(0.1))
    }
    XCTFail("Expected a visible hit target: \(element)")
  }

  private func attachScreen(_ name: String) {
    let attachment = XCTAttachment(screenshot: app.screenshot())
    attachment.name = name
    attachment.lifetime = .keepAlways
    add(attachment)
  }

  func testLargestPlannerAccessibilityDiagnostics() throws {
    continueAfterFailure = false
    app.launch()
    openPlan()
    let manage = app.buttons["Manage tasks and availability"]
    visible(manage)
    manage.tap()
    app.buttons["Add course"].tap()
    app.buttons["Add task"].tap()
    app.buttons["Save"].tap()
    let generate = app.buttons["Generate 14-day preview"]
    reveal(generate, upward: true)
    generate.tap()
    let approve = app.buttons["Approve this plan"]
    reveal(approve, upward: true)
    approve.tap()

    app.terminate()
    app.launchArguments = [
      "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL",
    ]
    app.launch()
    openPlan()
    let heading = app.staticTexts["study-plan-heading"]
    visible(heading)
    try diagnoseAccessibility("approved-top")
    centerForAudit(manage)
    try diagnoseAccessibility("approved-workload")
    centerForAudit(generate)
    try diagnoseAccessibility("approved-generate")
    generate.tap()
    let discard = app.buttons["Discard preview"]
    centerForAudit(discard)
    try diagnoseAccessibility("active-preview")
    centerForAudit(app.staticTexts["Over Capacity"].firstMatch)
    try diagnoseAccessibility("feasibility")

    // Preserve the historical audit viewport with an empty workload and a stale approval.
    app.terminate()
    app.launchArguments = []
    app.launch()
    openPlan()
    visible(manage)
    manage.tap()
    for name in ["New assignment", "New course"] {
      let row = app.buttons[name].firstMatch
      visible(row)
      row.swipeLeft()
      app.buttons["Delete"].firstMatch.tap()
    }
    app.buttons["Save"].tap()
    app.terminate()
    app.launchArguments = [
      "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL",
    ]
    app.launch()
    openPlan()
    visible(heading)
    try diagnoseAccessibility("empty-stale-top")
    centerForAudit(manage)
    try diagnoseAccessibility("empty-stale-workload")
    centerForAudit(generate)
    try diagnoseAccessibility("empty-stale-generate")
  }

  private func openPlan() {
    let tab = app.tabBars.buttons["Plan"]
    visible(tab)
    tab.tap()
    visible(app.staticTexts["study-plan-heading"])
  }

  private func openScenario() {
    let link = app.buttons["Plan Lab"].firstMatch
    reveal(link, upward: false)
    link.tap()
  }

  private func openSettings() {
    let button = app.navigationBars["Plan"].buttons["Settings"]
    visible(button)
    button.tap()
  }

  private func diagnoseAccessibility(_ checkpoint: String) throws {
    attachScreen(checkpoint)
    let tree = app.debugDescription
    let attachment = XCTAttachment(string: tree)
    attachment.name = "\(checkpoint)-hierarchy"
    attachment.lifetime = .keepAlways
    add(attachment)
    print("Accessibility checkpoint \(checkpoint): UICTContentSizeCategoryAccessibilityXXXL, Light, window \(app.frame)")
    let original = continueAfterFailure
    continueAfterFailure = true
    defer { continueAfterFailure = original }
    try app.performAccessibilityAudit(for: [.textClipped, .sufficientElementDescription]) { issue in
      print("Accessibility issue [\(checkpoint)] \(issue.auditType.rawValue): \(issue.detailedDescription)")
      if let element = issue.element {
        print("identifier=\(element.identifier), label=\(element.label), value=\(String(describing: element.value)), frame=\(element.frame); parent hierarchy in \(checkpoint)-hierarchy")
      } else {
        print("Accessibility issue [\(checkpoint)] has no associated element")
      }
      return false
    }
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
    verifyReport(status, scheduledMinutes: scheduledMinutes)
    try requestCapture(name)
  }

  private func verifyReport(_ status: String, scheduledMinutes: Int? = nil) {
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
    XCTAssertTrue(viewport.contains(label.frame), "Inspect the visible report status")
    if let scheduledMinutes {
      XCTAssertTrue(metric.exists && viewport.contains(metric.frame),
                    "Inspect the visible scheduled duration")
      XCTAssertEqual(metric.value as? String, "\(scheduledMinutes) min")
    }
  }

  private func enableSystemReduceMotion() {
    let settings = XCUIApplication(bundleIdentifier: "com.apple.Preferences")
    settings.launch()
    let accessibility = settings.staticTexts["Accessibility"].firstMatch
    for _ in 0..<4 where !accessibility.isHittable { settings.swipeUp() }
    visible(accessibility)
    accessibility.tap()
    let motion = settings.staticTexts["Motion"].firstMatch
    for _ in 0..<4 where !motion.isHittable { settings.swipeUp() }
    visible(motion)
    motion.tap()
    let reduce = settings.switches["Reduce Motion"].firstMatch
    visible(reduce)
    XCTAssertEqual(reduce.value as? String, "0", "The first clip was recorded with default motion.")
    reduce.tap()
    XCTAssertEqual(reduce.value as? String, "1", "The second clip uses the iOS Reduce Motion setting.")
    app.activate()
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
    try capture("01-planner", showing: app.tabBars.buttons["Today"])
    XCTAssertTrue(app.navigationBars["Today"].exists)
    let history = app.buttons["study-history"]
    visible(history)
    history.tap()
    XCTAssertTrue(app.staticTexts["No study sessions yet"].waitForExistence(timeout: 10))
    let historyBack = app.navigationBars["Study History"].buttons.firstMatch
    visible(historyBack)
    historyBack.tap()
    let setup = app.buttons["first-plan-setup-action"]
    visible(setup)
    XCTAssertEqual(setup.label, "Add course")
    setup.tap()
    visible(app.buttons["Add course"])
    app.buttons["Cancel"].tap()
    visible(setup)
    XCTAssertEqual(setup.label, "Add course")
    let workload = app.tabBars.buttons["Workload"]
    visible(workload)
    workload.tap()
    let courses = app.buttons["workload-courses"]
    visible(courses)
    courses.tap()
    visible(app.buttons["Add course"])
    app.buttons["Cancel"].tap()
    openPlan()
    let manage = app.buttons["Manage tasks and availability"]
    visible(manage)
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
    let start = app.steppers["Start: 18:00"]
    XCTAssertTrue(start.waitForExistence(timeout: 10))
    centerInViewport(start)
    try capture("05-study-availability", showing: start.buttons.firstMatch)
    app.buttons["Cancel"].tap()
    let generate = app.buttons["Generate 14-day preview"]
    reveal(generate, upward: true)
    generate.tap()
    reveal(app.buttons["Discard preview"], upward: true)
    try captureReport("06-feasibility-report", status: "No tasks to schedule.", scheduledMinutes: 0)
    openScenario()
    try capture("07-what-if", showing: app.buttons["Create scenario"])
    let back = app.navigationBars["Plan Lab"].buttons.firstMatch
    visible(back)
    back.tap()
    openSettings()
    try capture("08-settings", showing: app.navigationBars["Settings"])

    app.buttons["Done"].tap()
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
    try verifyDeadlineReviewCancellation()
    reveal(approve, upward: false)
    approve.tap()
    XCTAssertTrue(app.buttons["Approve this plan"].waitForNonExistence(timeout: 10))
    reveal(generate, upward: false)
    generate.tap()
    reveal(app.buttons["Discard preview"], upward: true)
    app.buttons["Discard preview"].tap()
    app.terminate()
    app.launch()
    openPlan()
    visible(manage)
    try captureReport("12-approved-schedule", status: "Over Capacity")

    app.tabBars.buttons["Today"].tap()
    let reviewGap = app.buttons["review-deadline-gap"]
    try capture("18-today-deadline-gap", showing: reviewGap)
    XCTAssertFalse(app.buttons["Open plan"].exists)
    reviewGap.tap()
    let addTime = app.buttons["add-deadline-study-time"]
    reveal(addTime, upward: true)
    attachScreen("Deadline Gap after opening from Today")
    reveal(app.buttons["Discard preview"], upward: true)
    app.buttons["Discard preview"].tap()

    openScenario()
    let create = app.buttons["Create scenario"]
    visible(create)
    create.tap()
    let available = app.cells.containing(.staticText, identifier: "Available minutes").firstMatch
    try capture("10-scenario-comparison", showing: available)
    let edit = app.buttons["Edit scenario"]
    reveal(edit, upward: true)
    edit.tap()
    let addTask = app.buttons["Add task"]
    reveal(addTask, upward: true)
    addTask.tap()
    app.buttons["Save"].tap()
    verifyScenarioDuration(baseline: "60 min", proposed: "120 min", change: "+60 min")
    attachScreen("Scenario required minutes increased")
    reveal(app.staticTexts["Baseline: Over Capacity · Proposed: Over Capacity"], upward: true)
    let discard = app.buttons["Discard scenario"]
    reveal(discard, upward: true)
    discard.tap()
    visible(create)
    create.tap()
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
    verifyScenarioDuration(baseline: "60 min", proposed: "0 min", change: "-60 min")
    attachScreen("Scenario required minutes decreased")
    reveal(app.staticTexts["Baseline: Over Capacity · Proposed: Fully Scheduled"], upward: true)
    let apply = app.buttons["Apply scenario"]
    reveal(apply, upward: true)
    apply.tap()
    visible(create)
    app.terminate()
    app.launch()
    openPlan()
    visible(manage)
    let emptyStatus = app.staticTexts["No tasks to schedule."].firstMatch
    for _ in 0..<3 where !emptyStatus.exists { app.swipeUp() }
    XCTAssertTrue(emptyStatus.waitForExistence(timeout: 10))

    try verifyWorkloadEdits(manage: manage)
    try verifyLargeTypePlanner()
  }

  func testDeadlineGapScreens() throws {
    continueAfterFailure = false
    app.launch()
    openPlan()
    let manage = app.buttons["Manage tasks and availability"]
    visible(manage)
    manage.tap()
    app.buttons["Add course"].tap()
    app.buttons["Add task"].tap()
    app.buttons["Save"].tap()
    let generate = app.buttons["Generate 14-day preview"]
    visible(generate)
    generate.tap()
    reveal(app.buttons["add-deadline-study-time"], upward: true)
    try verifyDeadlineReviewCancellation()
    app.buttons["Approve this plan"].tap()
    app.tabBars.buttons["Today"].tap()
    try capture("18-today-deadline-gap", showing: app.buttons["review-deadline-gap"])
  }

  private func verifyDeadlineReviewCancellation() throws {
    let addTime = app.buttons["add-deadline-study-time"]
    reveal(addTime, upward: false)
    try capture("15-deadline-gap", showing: addTime)
    addTime.tap()
    try capture("16-study-time-editor", showing: app.buttons["Preview changes"])
    let addWindow = app.buttons["Add study window"]
    reveal(addWindow, upward: true)
    addWindow.tap()
    app.buttons["Cancel"].tap()

    let editTime = app.buttons["Add study time"]
    visible(editTime)
    editTime.tap()
    visible(app.buttons["Preview changes"])
    XCTAssertFalse(app.buttons.matching(NSPredicate(format: "label CONTAINS '18:00'")).firstMatch.exists)
    app.buttons["Preview changes"].tap()
    let remaining = app.staticTexts["60 min still to schedule"]
    reveal(remaining, upward: false)
    try capture("17-study-time-preview", showing: remaining)
    XCTAssertFalse(app.buttons["Save study time and approve plan"].exists)
    XCTAssertFalse(app.buttons["Save study time and approve partial plan"].exists)
    app.navigationBars["Study Time"].buttons.firstMatch.tap()
    reveal(app.buttons["Approve this plan"], upward: true)
  }

  private func verifyScenarioDuration(baseline: String, proposed: String, change: String) {
    let cells = app.descendants(matching: .any)
    let baselineCell = cells.matching(identifier: "scenario-Required minutes-baseline").firstMatch
    reveal(baselineCell, upward: false)
    let proposedCell = cells.matching(identifier: "scenario-Required minutes-proposed").firstMatch
    let updatedValue = XCTNSPredicateExpectation(
      predicate: NSPredicate(format: "value == %@", proposed), object: proposedCell)
    XCTAssertEqual(XCTWaiter.wait(for: [updatedValue], timeout: 10), .completed)
    for (key, value) in [("baseline", baseline), ("proposed", proposed), ("change", change)] {
      let cell = cells.matching(identifier: "scenario-Required minutes-\(key)").firstMatch
      XCTAssertTrue(cell.exists)
      XCTAssertEqual(cell.value as? String, value, "Scenario required minutes, \(key)")
    }
  }

  private func verifyLargeTypePlanner() throws {
    app.terminate()
    app.launchArguments += [
      "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL",
    ]
    app.launch()
    openPlan()
    let heading = app.staticTexts["study-plan-heading"].firstMatch
    XCTAssertTrue(heading.waitForExistence(timeout: 12))
    XCTAssertTrue(app.frame.contains(heading.frame))
    try requestCapture("14-large-type-planner")
    let manage = app.buttons["Manage tasks and availability"]
    centerForAudit(manage)
    XCTAssertGreaterThanOrEqual(manage.frame.height, 44)
    XCTAssertLessThanOrEqual(manage.frame.maxX, app.frame.maxX)
    try diagnoseAccessibility("Accessibility-size planner controls")
  }

  private func centerForAudit(_ element: XCUIElement) {
    centerInViewport(element)
    visible(element)
  }

  private func centerInViewport(_ element: XCUIElement) {
    let viewport = app.frame.insetBy(dx: 0, dy: 100)
    let middle = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6))
    let up = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.43))
    let down = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.77))
    for _ in 0..<8 {
      if element.exists && viewport.contains(element.frame) { break }
      let target = element.exists && element.frame.minY < viewport.minY ? down : up
      middle.press(forDuration: 0.1, thenDragTo: target, withVelocity: .slow, thenHoldForDuration: 0.3)
    }
    XCTAssertTrue(viewport.contains(element.frame), "Inspect the entire element in the viewport")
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
    let stale = app.staticTexts["This schedule is outdated. Generate a new preview."].firstMatch
    for _ in 0..<4 where !stale.isHittable { app.swipeUp() }
    XCTAssertTrue(stale.waitForExistence(timeout: 12))
    XCTAssertTrue(app.frame.insetBy(dx: 0, dy: 100).contains(stale.frame))
    attachScreen("Stale approved schedule")
    reveal(manage, upward: false)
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
    openSettings()
    visible(app.navigationBars["Settings"])
    try requestCapture("motion-normal-start")
    app.terminate()
    app.launch()
    openPlan()
    reveal(generate, upward: true)
    generate.tap()
    verifyReport("Fully Scheduled", scheduledMinutes: 30)
    try requestCapture("motion-normal-stop")
    try requestCapture("13-feasible-schedule")
    let session = app.descendants(matching: .any)
      .matching(NSPredicate(format: "identifier BEGINSWITH %@", "study-session-")).firstMatch
    for _ in 0..<4 where !session.isHittable { app.swipeUp() }
    XCTAssertTrue(session.waitForExistence(timeout: 12))
    XCTAssertTrue(app.frame.insetBy(dx: 0, dy: 90).contains(session.frame))
    XCTAssertTrue(session.label.contains("New assignment revised"))
    XCTAssertTrue(session.label.contains("New course lab"))
    XCTAssertTrue(session.label.contains("30 min"))
    attachScreen("Dated feasible timeline")
    let discardPreview = app.buttons["Discard preview"]
    for _ in 0..<3 where !discardPreview.isHittable { app.swipeDown() }
    visible(discardPreview)
    discardPreview.tap()
    enableSystemReduceMotion()
    openSettings()
    visible(app.navigationBars["Settings"])
    try requestCapture("motion-reduced-start")
    app.terminate()
    app.launch()
    openPlan()
    reveal(generate, upward: true)
    generate.tap()
    verifyReport("Fully Scheduled", scheduledMinutes: 30)
    try requestCapture("motion-reduced-stop")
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
    openPlan()
    visible(manage)
    manage.tap()
    visible(app.buttons["Add course"])
    XCTAssertFalse(renamed.exists)
    XCTAssertFalse(revised.exists)
    XCTAssertFalse(app.buttons["Add task"].isEnabled)
    app.buttons["Cancel"].tap()
    verifyQuickTask()
  }

  private func verifyQuickTask() {
    let workload = app.tabBars.buttons["Workload"]
    visible(workload)
    workload.tap()
    let add = app.navigationBars["Workload"].buttons["Add task"]
    visible(add)
    add.tap()
    let course = app.buttons["Add course"]
    visible(course)
    course.tap()
    app.buttons["Save"].tap()

    visible(add)
    add.tap()
    let name = app.textFields["Task name"]
    visible(name)
    XCTAssertFalse(app.buttons["Save"].isEnabled)
    name.tap()
    name.typeText("Quick revision")
    app.buttons["Save"].tap()
    let tasks = app.buttons["workload-tasks"]
    visible(tasks)
    tasks.tap()
    visible(app.buttons["Quick revision"])
    app.buttons["Cancel"].tap()
  }
}
