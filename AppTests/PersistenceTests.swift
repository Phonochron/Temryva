import Foundation
import StudyPlannerCore
import SwiftData
import XCTest

@testable import Temryva

@MainActor
final class PersistenceTests: XCTestCase {
  func testStudyProgressPersistsWithoutReplacingApproval() throws {
    let configuration = ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
    let container = try ModelContainer(for: StoredPlanner.self, configurations: configuration)
    let store = try PlannerStore(container: container)
    let course = Course(name: "Biology")
    let task = AcademicTask(courseID: course.id, title: "Read chapter",
                            deadline: .now.addingTimeInterval(86_400), minutes: 60)
    var input = PlannerInput()
    input.courses = [course]
    input.tasks = [task]
    try store.save(input: input)
    let revision = store.state.revision
    try store.approve(Scheduler.generate(input, context: store.planningContext()), input: input, revision: revision)
    let approval = store.state.approvedPlan
    try store.recordStudyProgress(taskID: task.id, minutes: 30, revision: revision)
    XCTAssertEqual(store.state.input.tasks.first?.remainingMinutes, 30)
    XCTAssertEqual(store.state.approvedPlan, approval)
    let savedEntry = try XCTUnwrap(store.state.studyHistory.first)
    XCTAssertEqual(savedEntry.taskTitle, "Read chapter")
    XCTAssertEqual(savedEntry.courseName, "Biology")
    XCTAssertEqual(savedEntry.minutes, 30)
    XCTAssertThrowsError(try store.recordStudyProgress(taskID: task.id, minutes: 30, revision: revision))
    XCTAssertThrowsError(try store.recordStudyProgress(taskID: task.id, minutes: 31, revision: store.state.revision))
    XCTAssertEqual(store.state.studyHistory, [savedEntry])
    XCTAssertEqual(try PlannerStore(container: container).state, store.state)
    input.tasks.removeAll()
    input.courses.removeAll()
    try store.save(input: input)
    XCTAssertEqual(try PlannerStore(container: container).state.studyHistory, [savedEntry])
  }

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
    try store.approve(report, input: input, revision: revision)
    let approved = store.state
    var yesterday = store.planningContext()
    yesterday.start = yesterday.start.addingTimeInterval(-36 * 3600)
    let oldReport = Scheduler.generate(input, context: yesterday)
    XCTAssertThrowsError(try store.approve(oldReport, input: input, revision: revision))
    var different = input
    different.tasks[0].remainingMinutes = 30
    let differentReport = Scheduler.generate(different, context: store.planningContext())
    XCTAssertThrowsError(try store.approve(differentReport, input: different, revision: revision))
    XCTAssertEqual(store.state, approved)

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
    XCTAssertThrowsError(try store.approve(report, input: approved.input, revision: revision))
    let zone = store.state.timeZoneID == "UTC" ? "Asia/Jakarta" : "UTC"
    try store.setTimeZone(zone)
    XCTAssertThrowsError(try store.approve(report, input: input, revision: store.state.revision))
    XCTAssertEqual(try PlannerStore(container: container).state.approvedPlan, approved.approvedPlan)
    input.tasks.removeAll()
    input.courses.removeAll()
    try store.save(input: input)
    XCTAssertEqual(try PlannerStore(container: container).state.input, input)
  }

  func testUndoLatestStudyLogRestoresWorkloadOnceAfterReload() throws {
    let configuration = ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
    let container = try ModelContainer(for: StoredPlanner.self, configurations: configuration)
    let store = try PlannerStore(container: container)
    let course = Course(name: "Biology")
    let task = AcademicTask(courseID: course.id, title: "Review", deadline: .now.addingTimeInterval(86_400), minutes: 60)
    var input = PlannerInput()
    input.courses = [course]
    input.tasks = [task]
    try store.save(input: input)
    let report = Scheduler.generate(input, context: store.planningContext())
    try store.approve(report, input: input, revision: store.state.revision)
    let approval = store.state.approvedPlan
    let earlier = try store.recordStudyProgress(taskID: task.id, minutes: 10, revision: store.state.revision)
    let latest = try store.recordStudyProgress(taskID: task.id, minutes: 50, revision: store.state.revision)

    let reopened = try PlannerStore(container: container)
    XCTAssertEqual(reopened.undoableStudyLog?.id, latest.id)
    XCTAssertThrowsError(try reopened.undoStudyProgress(entryID: earlier.id))
    try reopened.undoStudyProgress(entryID: latest.id)
    XCTAssertEqual(reopened.state.input.tasks.first?.remainingMinutes, 50)
    XCTAssertEqual(reopened.state.studyHistory, [earlier])
    XCTAssertEqual(reopened.state.approvedPlan, approval)
    XCTAssertNil(reopened.undoableStudyLog)
    XCTAssertThrowsError(try reopened.undoStudyProgress(entryID: latest.id))
    XCTAssertEqual(try PlannerStore(container: container).state, reopened.state)

    let newLog = try reopened.recordStudyProgress(taskID: task.id, minutes: 10, revision: reopened.state.revision)
    var edited = reopened.state.input
    edited.tasks[0].remainingMinutes = 25
    try reopened.save(input: edited)
    let editedState = reopened.state
    XCTAssertNil(reopened.undoableStudyLog)
    XCTAssertThrowsError(try reopened.undoStudyProgress(entryID: newLog.id))
    XCTAssertEqual(reopened.state, editedState)
  }

  func testReadOnlyStoreRejectsScenarioSaveAndRetainsDiskState() throws {
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: directory) }
    let url = directory.appendingPathComponent("planner.store")
    let baseline: PlannerState = try {
      let config = ModelConfiguration(url: url, cloudKitDatabase: .none)
      let container = try ModelContainer(for: StoredPlanner.self, configurations: config)
      let store = try PlannerStore(container: container)
      var draft = ScenarioDraft(state: store.state, context: store.planningContext())
      draft.input.courses = [Course(name: "Read-only fixture")]
      draft.input.tasks = [AcademicTask(courseID: draft.input.courses[0].id, title: "Practice",
                                       deadline: .now.addingTimeInterval(86_400), minutes: 30)]
      try store.apply(draft)
      try store.recordStudyProgress(
        taskID: draft.input.tasks[0].id, minutes: 10, revision: store.state.revision)
      return store.state
    }()

    let readOnly = ModelConfiguration(url: url, allowsSave: false, cloudKitDatabase: .none)
    let container = try ModelContainer(for: StoredPlanner.self, configurations: readOnly)
    let store = try PlannerStore(container: container)
    XCTAssertEqual(store.state, baseline)
    var draft = ScenarioDraft(state: baseline, context: store.planningContext())
    draft.input.courses[0].name = "Failed write"
    XCTAssertThrowsError(try store.apply(draft))
    let task = try XCTUnwrap(baseline.input.tasks.first)
    XCTAssertThrowsError(try store.recordStudyProgress(taskID: task.id, minutes: 10, revision: baseline.revision))
    let entry = try XCTUnwrap(store.undoableStudyLog)
    XCTAssertThrowsError(try store.undoStudyProgress(entryID: entry.id))
    XCTAssertEqual(store.state, baseline)
    let reopened = try ModelContainer(for: StoredPlanner.self, configurations: readOnly)
    XCTAssertEqual(try PlannerStore(container: reopened).state, baseline)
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

  func testAvailabilityAndCommitmentEditsReopenWithoutReplacingApprovedPlan() throws {
    let config = ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
    let container = try ModelContainer(for: StoredPlanner.self, configurations: config)
    let store = try PlannerStore(container: container)
    let instant = Date(timeIntervalSince1970: 1_893_456_000)
    let context = PlanningContext(start: instant, timeZoneID: "UTC")
    try store.setTimeZone("UTC")
    var draft = ScenarioDraft(state: store.state, context: context)
    let course = Course(name: "Fixture Physics")
    draft.input.courses = [course]
    draft.input.tasks = [AcademicTask(courseID: course.id, title: "Workbook",
      deadline: instant.addingTimeInterval(24 * 3600), minutes: 60)]
    draft.input.availability = [WeeklyWindow(weekday: 3, startMinute: 60, endMinute: 240)]
    draft.input.commitments = [
      FixedCommitment(title: "Lab", start: instant.addingTimeInterval(3600),
                      end: instant.addingTimeInterval(7200)),
      FixedCommitment(title: "Seminar", start: instant.addingTimeInterval(7200),
                      end: instant.addingTimeInterval(10800), repeatsWeekly: true),
    ]
    try store.apply(draft)
    let seeded = store.state
    XCTAssertEqual(seeded.approvedPlan?.report.status, .fullyScheduled)
    XCTAssertEqual(seeded.approvedPlan?.report.scheduledMinutes, 60)
    XCTAssertEqual(try PlannerStore(container: container).state, seeded)
    var edits = seeded.input
    edits.availability[0].endMinute = 270
    edits.commitments[0].title = "Rescheduled lab"
    edits.commitments[1].repeatsWeekly = false
    try store.save(input: edits)
    XCTAssertEqual(try PlannerStore(container: container).state.input, edits)
    edits.availability.removeAll()
    edits.commitments.removeAll()
    try store.save(input: edits)
    let reopened = try PlannerStore(container: container).state
    XCTAssertEqual(reopened.input, edits)
    XCTAssertEqual(reopened.approvedPlan, seeded.approvedPlan)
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
    let report = Scheduler.generate(input, context: store.planningContext())
    try store.approve(report, input: input, revision: store.state.revision)
    let approved = store.state
    XCTAssertNotNil(approved.approvedPlan)
    var draft = ScenarioDraft(state: store.state, context: store.planningContext())
    draft.input.courses[0].name = "Discarded edit"
    // No apply call: draft edits must never reach persistence.
    let reopenedContainer = try ModelContainer(
      for: StoredPlanner.self, configurations: configuration)
    let reopened = try PlannerStore(container: reopenedContainer)
    XCTAssertEqual(reopened.state.input, input)
    XCTAssertEqual(reopened.state.input.courses[0].name, "Algorithms")
    XCTAssertEqual(reopened.state, approved)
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
