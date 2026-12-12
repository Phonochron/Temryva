import Foundation
import StudyPlannerCore
import SwiftData
import XCTest

@testable import Temryva

@MainActor
final class PersistenceTests: XCTestCase {
  func testInvalidInputAndStaleApprovalPreserveApprovedSnapshot() throws {
    let configuration = ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
    let container = try ModelContainer(for: StoredPlanner.self, configurations: configuration)
    let store = try PlannerStore(container: container)
    var input = PlannerInput()
    input.courses = [Course(name: "Fixture Biology")]
    input.tasks = [AcademicTask(courseID: input.courses[0].id, title: "Read chapter",
                                deadline: .now.addingTimeInterval(86_400), minutes: 60)]
    try store.save(input: input)
    let revision = store.state.revision
    let report = Scheduler.generate(input, context: store.planningContext())
    XCTAssertNil(store.state.approvedPlan)
    try store.approve(report, revision: revision)
    let approved = store.state

    var invalid = input
    invalid.courses.removeAll()
    XCTAssertThrowsError(try store.save(input: invalid))
    invalid = input
    invalid.courses[0].name = "  "
    XCTAssertThrowsError(try store.save(input: invalid))
    XCTAssertEqual(try PlannerStore(container: container).state, approved)

    input.tasks[0].remainingMinutes = 0
    input.tasks[0].estimatedMinutes = 90
    input.tasks[0].priority = .high
    input.courses[0].name = "Updated Biology"
    input.courses.append(Course(name: "Unreferenced course"))
    try store.save(input: input)
    XCTAssertEqual(try PlannerStore(container: container).state.input, input)
    XCTAssertThrowsError(try store.approve(report, revision: revision))
    let zone = store.state.timeZoneID == "UTC" ? "Asia/Jakarta" : "UTC"
    try store.setTimeZone(zone)
    XCTAssertThrowsError(try store.approve(report, revision: store.state.revision))
    XCTAssertEqual(try PlannerStore(container: container).state.approvedPlan, approved.approvedPlan)
    input.tasks.removeAll()
    input.courses.removeAll()
    try store.save(input: input)
    XCTAssertEqual(try PlannerStore(container: container).state.input, input)
  }

  func testInvalidAndStaleScenarioLeavePersistedStateIntact() throws {
    let configuration = ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
    let container = try ModelContainer(for: StoredPlanner.self, configurations: configuration)
    let store = try PlannerStore(container: container)
    var draft = ScenarioDraft(state: store.state, context: store.planningContext())
    let initial = store.state
    draft.input.availability = [WeeklyWindow(weekday: 8, startMinute: 60, endMinute: 120)]
    XCTAssertThrowsError(try store.apply(draft))
    XCTAssertEqual(try PlannerStore(container: container).state, initial)
    draft.input = initial.input
    try store.save(input: initial.input)
    let updated = store.state
    XCTAssertThrowsError(try store.apply(draft))
    XCTAssertEqual(try PlannerStore(container: container).state, updated)
  }

  func testUnsupportedAndCorruptRecordsAreNotReplaced() throws {
    for version in [1, 99] {
      let configuration = ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
      let container = try ModelContainer(for: StoredPlanner.self, configurations: configuration)
      let writer = ModelContext(container)
      let payload = Data("invalid JSON".utf8)
      let record = StoredPlanner(payload: payload)
      record.schemaVersion = version
      writer.insert(record)
      try writer.save()
      XCTAssertThrowsError(try PlannerStore(container: container)) { error in
        if version == 1 {
          XCTAssertTrue(error is DecodingError)
        } else {
          XCTAssertTrue(error.localizedDescription.contains("Unsupported"))
        }
      }
      let records = try ModelContext(container).fetch(FetchDescriptor<StoredPlanner>())
      XCTAssertEqual(records.count, 1)
      XCTAssertEqual(records.first?.schemaVersion, version)
      XCTAssertEqual(records.first?.payload, payload)
    }
  }

  func testDiskReloadAndDiscardDoNotLoseData() throws {
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: directory) }
    let url = directory.appendingPathComponent("planner.store")
    let configuration = ModelConfiguration(url: url, cloudKitDatabase: .none)
    let container = try ModelContainer(for: StoredPlanner.self, configurations: configuration)
    let store = try PlannerStore(container: container)
    var input = PlannerInput()
    input.courses = [Course(name: "Algorithms")]
    try store.save(input: input)
    var draft = ScenarioDraft(state: store.state, context: store.planningContext())
    draft.input.courses[0].name = "Discarded edit"
    // No apply call: draft edits must never reach persistence.
    let reopenedContainer = try ModelContainer(
      for: StoredPlanner.self, configurations: configuration)
    let reopened = try PlannerStore(container: reopenedContainer)
    XCTAssertEqual(reopened.state.input, input)
    XCTAssertEqual(reopened.state.input.courses[0].name, "Algorithms")
  }

  func testApplyPersistsInputAndScheduleTogether() throws {
    let configuration = ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
    let container = try ModelContainer(for: StoredPlanner.self, configurations: configuration)
    let store = try PlannerStore(container: container)
    var draft = ScenarioDraft(state: store.state, context: store.planningContext())
    draft.input.courses = [Course(name: "Applied course")]
    try store.apply(draft)
    let reloaded = try PlannerStore(container: container)
    XCTAssertEqual(reloaded.state.input, draft.input)
    XCTAssertEqual(reloaded.state.approvedPlan?.input, draft.input)
    XCTAssertEqual(reloaded.state.revision, 1)
  }
}
