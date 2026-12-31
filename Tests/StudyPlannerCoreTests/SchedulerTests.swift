import Foundation
import XCTest

import StudyPlannerCore

final class SchedulerTests: XCTestCase {
  func testPlanningDayUsesSelectedZone() {
    let midnight = Date(timeIntervalSince1970: 1_893_456_000)
    let afterMidnight = midnight.addingTimeInterval(60)
    let beforeMidnight = midnight.addingTimeInterval(-60)
    XCTAssertFalse(PlanningContext(start: beforeMidnight, timeZoneID: "UTC")
      .isOnPlanningDay(afterMidnight))
    XCTAssertTrue(PlanningContext(start: beforeMidnight, timeZoneID: "America/Los_Angeles")
      .isOnPlanningDay(afterMidnight))
  }

  func testDeterministicTiesAndCompletedWork() {
    var input = fixture(minutes: 60, capacity: 120)
    input.tasks[0].id = UUID(uuidString: "00000000-0000-4000-8000-000000000002")!
    var first = input.tasks[0]
    first.id = UUID(uuidString: "00000000-0000-4000-8000-000000000001")!
    var complete = first
    complete.id = UUID(uuidString: "00000000-0000-4000-8000-000000000003")!
    complete.remainingMinutes = 0
    input.tasks.append(contentsOf: [first, complete])
    let report = Scheduler.generate(input, context: context)
    XCTAssertEqual(report.requiredMinutes, 120)
    XCTAssertEqual(report.sessions.map(\.taskID), [first.id, input.tasks[0].id])
    input.tasks.reverse()
    XCTAssertEqual(Scheduler.generate(input, context: context), report)
    input.tasks = [complete]
    let empty = Scheduler.generate(input, context: context)
    XCTAssertEqual(empty.status, .fullyScheduled)
    XCTAssertEqual(empty.requiredMinutes, 0)
    XCTAssertTrue(empty.sessions.isEmpty)
  }

  func testFragmentationIsNotCapacityProof() {
    var input = fixture(minutes: 60, capacity: 100)
    let window = input.availability[0]
    input.availability = [0, 30, 60, 90].map { offset in
      WeeklyWindow(weekday: window.weekday, startMinute: window.startMinute + offset,
                   endMinute: window.startMinute + offset + 15)
    }
    let report = Scheduler.generate(input, context: context)
    XCTAssertEqual(report.availableMinutes, 120)
    XCTAssertEqual(report.unscheduledMinutes, 60)
    XCTAssertNil(report.nextDeadlineShortfall)
    XCTAssertEqual(report.status, .needsAdjustment)
  }

  func testMultipleCoursesAdjacentWindowsAndCommitment() {
    var input = fixture(minutes: 60)
    let secondCourse = Course(name: "Fixture Chemistry")
    input.courses.append(secondCourse)
    input.tasks.append(AcademicTask(courseID: secondCourse.id, title: "Lab",
      deadline: start.addingTimeInterval(180 * 60), minutes: 60))
    input.tasks[0].deadline = start.addingTimeInterval(60 * 60)
    let weekday = input.availability[0].weekday
    input.availability = [
      WeeklyWindow(weekday: weekday, startMinute: 0, endMinute: 90),
      WeeklyWindow(weekday: weekday, startMinute: 90, endMinute: 180),
    ]
    let blockStart = start.addingTimeInterval(60 * 60)
    let blockEnd = start.addingTimeInterval(120 * 60)
    input.commitments = [FixedCommitment(title: "Fixture lecture", start: blockStart, end: blockEnd)]
    let report = Scheduler.generate(input, context: context)
    XCTAssertEqual(report.status, .fullyScheduled)
    XCTAssertEqual(report.requiredMinutes, report.scheduledMinutes + report.unscheduledMinutes)
    XCTAssertEqual(report.sessions.map(\.taskID), input.tasks.map(\.id))
    for (session, task) in zip(report.sessions, input.tasks) {
      XCTAssertGreaterThanOrEqual(session.start, start)
      XCTAssertLessThanOrEqual(session.end, task.deadline)
      XCTAssertTrue(session.end <= blockStart || session.start >= blockEnd)
      XCTAssertTrue((30...60).contains(session.minutes))
    }
    XCTAssertEqual(report.sessions.last?.start, blockEnd)
    let jakarta = PlanningContext(start: start, timeZoneID: "Asia/Jakarta")
    XCTAssertEqual(Scheduler.generate(input, context: jakarta).status, .overCapacity)
  }

  func testRejectsInvalidAvailabilityAndWeeklyCommitments() {
    for invalid in [
      WeeklyWindow(weekday: 0, startMinute: 0, endMinute: 60),
      WeeklyWindow(weekday: 1, startMinute: -1, endMinute: 60),
      WeeklyWindow(weekday: 1, startMinute: 60, endMinute: 1441),
      WeeklyWindow(weekday: 1, startMinute: 1380, endMinute: 60),
    ] {
      var input = fixture()
      input.availability = [invalid]
      XCTAssertEqual(Scheduler.generate(input, context: context).status, .invalidInput)
    }
    var input = fixture()
    let from = start.addingTimeInterval(23 * 3600)
    let to = start.addingTimeInterval(25 * 3600)
    input.commitments = [FixedCommitment(title: "Night lab", start: from, end: to)]
    XCTAssertTrue(Scheduler.validate(input, context: context).isEmpty)
    input.commitments[0].repeatsWeekly = true
    XCTAssertEqual(Scheduler.generate(input, context: context).status, .invalidInput)
    input.commitments[0].end = from
    XCTAssertEqual(Scheduler.generate(input, context: context).status, .invalidInput)
  }

  func testScenarioComparisonCountsMovedSessionsAndPreservesBaseline() throws {
    var state = PlannerState()
    state.input = fixture(minutes: 60, capacity: 120)
    var draft = ScenarioDraft(state: state, context: context)
    draft.input.availability[0].startMinute += 30
    XCTAssertEqual(draft.baseline.context, draft.proposed.context)
    XCTAssertEqual(draft.baseline.availableMinutes - draft.proposed.availableMinutes, 60)
    XCTAssertEqual(draft.baseline.scheduledMinutes, draft.proposed.scheduledMinutes)
    XCTAssertEqual(draft.baseline.unscheduledMinutes, draft.proposed.unscheduledMinutes)
    XCTAssertEqual(draft.changedSessions, 2)
    XCTAssertNotEqual(draft.input, state.input)
    XCTAssertNil(state.approvedPlan)
    let saved = try draft.applying(to: state)
    XCTAssertEqual(saved.revision, state.revision + 1)
    XCTAssertEqual(saved.approvedPlan?.report, draft.proposed)

    var evaluated = ScenarioDraft(state: state, context: context).evaluating(draft.input)
    XCTAssertEqual(evaluated.proposed, draft.proposed)
    XCTAssertEqual(evaluated.changedSessions, draft.changedSessions)
    XCTAssertEqual(try evaluated.applying(to: state), saved)
    evaluated.input = state.input
    XCTAssertEqual(evaluated.proposed, evaluated.baseline)
    XCTAssertEqual(evaluated.changedSessions, 0)
  }

  // Fixed instant; no dependency on Date.now.
  let start = Date(timeIntervalSince1970: 1_799_712_000)
  var context: PlanningContext { PlanningContext(start: start, timeZoneID: "UTC") }

  func fixture(minutes: Int = 120, capacity: Int = 120) -> PlannerInput {
    var input = PlannerInput()
    let course = Course(name: "Algorithms")
    input.courses = [course]
    input.tasks = [
      AcademicTask(
        courseID: course.id, title: "Assignment", deadline: start.addingTimeInterval(86400),
        minutes: minutes)
    ]
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = .gmt
    let minute =
      calendar.component(.hour, from: start) * 60 + calendar.component(.minute, from: start)
    input.availability = [
      WeeklyWindow(
        weekday: calendar.component(.weekday, from: start), startMinute: minute,
        endMinute: minute + capacity)
    ]
    return input
  }

  func testNormalAndDeterministic() {
    let input = fixture()
    let report = Scheduler.generate(input, context: context)
    XCTAssertEqual(report.status, .fullyScheduled)
    XCTAssertEqual(report.scheduledMinutes, 120)
    XCTAssertEqual(report.sessions.count, 2)
    XCTAssertEqual(report, Scheduler.generate(input, context: context))
  }

  func testCommitmentAndCapacityProof() {
    var input = fixture()
    input.commitments = [
      FixedCommitment(title: "Lecture", start: start, end: start.addingTimeInterval(3600))
    ]
    let report = Scheduler.generate(input, context: context)
    XCTAssertEqual(report.status, .overCapacity)
    XCTAssertEqual(report.unscheduledMinutes, 60)
    XCTAssertEqual(report.nextDeadlineShortfall?.deadline, input.tasks[0].deadline)
    XCTAssertEqual(report.nextDeadlineShortfall?.minutes, 60)
    XCTAssertTrue(report.sessions.allSatisfy { $0.start >= start.addingTimeInterval(3600) })
  }

  func testShortWorkIsAdjustmentNotProofOfOverload() {
    let report = Scheduler.generate(fixture(minutes: 20), context: context)
    XCTAssertEqual(report.status, .needsAdjustment)
    XCTAssertEqual(report.unscheduledMinutes, 20)
    XCTAssertNil(report.nextDeadlineShortfall)
  }

  func testDeadlineReviewSeparatesAvailableTimeFromThePlanningHorizon() throws {
    var state = PlannerState()
    state.input = fixture(minutes: 75, capacity: 120)
    // The first deadline clips today's window to ten minutes. Next week's window still counts toward the horizon.
    state.input.tasks[0].deadline = start.addingTimeInterval(10 * 60)
    let draft = ScenarioDraft(state: state, context: context)
    let gap = try XCTUnwrap(draft.baseline.nextDeadlineShortfall)
    XCTAssertGreaterThan(draft.baseline.availableMinutes, 75)
    XCTAssertEqual(gap.availableMinutes, 10)
    XCTAssertEqual(gap.minutes, 65)
    XCTAssertEqual(draft.baseline.unscheduledMinutes, 75)

    // Recreate the review with tomorrow's deadline and a ten-minute study window, then make room for two sessions.
    state.input = fixture(minutes: 75, capacity: 10)
    let review = ScenarioDraft(state: state, context: context)
    var proposed = review.input
    proposed.availability[0].endMinute = proposed.availability[0].startMinute + 75
    let evaluated = review.evaluating(proposed)
    XCTAssertEqual(evaluated.baseline.nextDeadlineShortfall?.availableMinutes, 10)
    XCTAssertEqual(evaluated.proposed.scheduledMinutes, 75)
    XCTAssertNil(evaluated.proposed.nextDeadlineShortfall)
    XCTAssertNil(state.approvedPlan)
    XCTAssertEqual(state.input.availability, review.input.availability)
    let approved = try evaluated.applying(to: state)
    XCTAssertEqual(approved.input, proposed)
    XCTAssertEqual(approved.approvedPlan?.report.scheduledMinutes, 75)
  }

  func testDeadlineGapDecodesWithoutAvailableMinutes() throws {
    let legacy = Data(#"{"deadline":0,"minutes":65}"#.utf8)
    let gap = try JSONDecoder().decode(DeadlineShortfall.self, from: legacy)
    XCTAssertEqual(gap.minutes, 65)
    XCTAssertNil(gap.availableMinutes)
  }

  func testOverdueOutsideHorizonAndInvalidInput() {
    var input = fixture()
    input.tasks[0].deadline = start.addingTimeInterval(-60)
    let overdue = Scheduler.generate(input, context: context)
    XCTAssertEqual(overdue.sessions.count, 0)
    XCTAssertNil(overdue.nextDeadlineShortfall)
    input.tasks[0].deadline = start.addingTimeInterval(15 * 86400)
    let outside = Scheduler.generate(input, context: context)
    XCTAssertEqual(outside.outsideHorizonTasks, 1)
    XCTAssertEqual(outside.requiredMinutes, 0)
    input.tasks[0].remainingMinutes = -1
    XCTAssertEqual(Scheduler.generate(input, context: context).status, .invalidInput)
  }

  func testScenarioIsolationApplyAndStaleness() throws {
    var state = PlannerState()
    state.input = fixture(minutes: 180)
    var draft = ScenarioDraft(state: state, context: context)
    draft.input.tasks[0].remainingMinutes = 120
    XCTAssertEqual(state.input.tasks[0].remainingMinutes, 180)
    XCTAssertEqual(draft.baseline.unscheduledMinutes, 60)
    XCTAssertEqual(draft.proposed.unscheduledMinutes, 0)
    let applied = try draft.applying(to: state)
    XCTAssertEqual(applied.input.tasks[0].remainingMinutes, 120)
    XCTAssertNotNil(applied.approvedPlan)
    state.revision += 1
    XCTAssertThrowsError(try draft.applying(to: state))
    XCTAssertTrue(applied.approvedPlan!.isStale(input: state.input, timeZoneID: "UTC"))
  }

  func testNoAvailabilityAndMergedWindows() {
    var input = fixture()
    input.availability.append(input.availability[0])
    XCTAssertEqual(Scheduler.generate(input, context: context).scheduledMinutes, 120)
    input.availability = []
    let report = Scheduler.generate(input, context: context)
    XCTAssertEqual(report.status, .overCapacity)
    XCTAssertEqual(report.availableMinutes, 0)
    XCTAssertTrue(report.sessions.isEmpty)
  }

  func testSnapshotRoundTrip() throws {
    var state = PlannerState()
    state.input = fixture()
    let report = Scheduler.generate(state.input, context: context)
    state.approvedPlan = ApprovedPlan(input: state.input, report: report, revision: 0)
    XCTAssertEqual(
      state, try JSONDecoder().decode(PlannerState.self, from: JSONEncoder().encode(state)))
  }

  func testStudyHistoryKeepsLegacySnapshotCompatible() throws {
    let legacy = Data(#"{"input":{"courses":[],"tasks":[],"availability":[],"commitments":[]},"timeZoneID":"UTC","revision":4}"#.utf8)
    var state = try JSONDecoder().decode(PlannerState.self, from: legacy)
    XCTAssertTrue(state.studyHistory.isEmpty)
    let encoder = JSONEncoder()
    encoder.outputFormatting = .sortedKeys
    XCTAssertEqual(
      try encoder.encode(state),
      Data(#"{"input":{"availability":[],"commitments":[],"courses":[],"tasks":[]},"revision":4,"timeZoneID":"UTC"}"#.utf8))
    let entry = StudyLogEntry(taskTitle: "Revision", courseName: "Biology", loggedAt: start, minutes: 30)
    state.appendStudyLog(entry)
    let reopened = try JSONDecoder().decode(PlannerState.self, from: encoder.encode(state))
    XCTAssertEqual(reopened.studyHistory, [entry])
  }

  func testGeneratedScheduleInvariants() {
    for amount in stride(from: 30, through: 600, by: 15) {
      var input = fixture(minutes: amount, capacity: 240)
      var second = input.tasks[0]
      second.id = UUID()
      second.priority = .high
      input.tasks.append(second)
      let report = Scheduler.generate(input, context: context)
      for (index, session) in report.sessions.enumerated() {
        XCTAssertGreaterThanOrEqual(session.start, start)
        XCTAssertLessThanOrEqual(session.end, input.tasks[0].deadline)
        XCTAssertTrue((30...60).contains(session.minutes))
        if index > 0 { XCTAssertGreaterThanOrEqual(session.start, report.sessions[index - 1].end) }
      }
      XCTAssertEqual(report.scheduledMinutes + report.unscheduledMinutes, report.requiredMinutes)
      for task in input.tasks {
        XCTAssertLessThanOrEqual(
          report.sessions.filter { $0.taskID == task.id }.reduce(0) { $0 + $1.minutes },
          task.remainingMinutes)
      }
    }
  }

  func testWeeklyCommitmentAndDeadlineTie() {
    var input = fixture(minutes: 60)
    var second = input.tasks[0]
    second.id = UUID()
    second.priority = .high
    input.tasks.append(second)
    input.commitments = [
      FixedCommitment(
        title: "Weekly class", start: start, end: start.addingTimeInterval(3600),
        repeatsWeekly: true)
    ]
    let report = Scheduler.generate(input, context: context)
    XCTAssertEqual(report.sessions.first?.taskID, second.id)
    XCTAssertEqual(report.scheduledMinutes, 60)
  }

  func testDSTAndHorizonUseCalendarDays() throws {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = try XCTUnwrap(TimeZone(identifier: "America/New_York"))
    let start = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 3, day: 8)))
    let context = PlanningContext(start: start, timeZoneID: "America/New_York")
    let course = Course(name: "Math")
    var input = PlannerInput()
    input.courses = [course]
    input.tasks = [
      AcademicTask(
        courseID: course.id, title: "DST", deadline: start.addingTimeInterval(86400), minutes: 60)
    ]
    input.availability = [WeeklyWindow(weekday: 1, startMinute: 60, endMinute: 240)]
    let report = Scheduler.generate(input, context: context)
    XCTAssertEqual(report.scheduledMinutes, 60)
    XCTAssertEqual(report.horizonEnd, calendar.date(byAdding: .day, value: 14, to: start))
    // 2 real hours on DST day, 3 the following Sunday.
    XCTAssertEqual(report.availableMinutes, 300)
  }

  func testDeadlineBoundaryAndSessionRemainders() {
    for minutes in [31, 59, 61, 80, 119, 121] {
      var input = fixture(minutes: minutes, capacity: 240)
      input.tasks[0].deadline = start.addingTimeInterval(Double(minutes * 60))
      let report = Scheduler.generate(input, context: context)
      XCTAssertEqual(report.scheduledMinutes, minutes)
      XCTAssertTrue(report.sessions.allSatisfy { $0.end <= input.tasks[0].deadline })
    }
  }
}
