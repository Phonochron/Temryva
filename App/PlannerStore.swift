import Foundation
import Observation
import StudyPlannerCore
import SwiftData

@Model
final class StoredPlanner {
  var schemaVersion: Int = 1
  var payload: Data
  init(payload: Data) { self.payload = payload }
}

/// One versioned snapshot keeps input, approved schedule and revision in the same save.
@MainActor @Observable
final class PlannerStore {
  private(set) var state: PlannerState
  private let context: ModelContext
  private let record: StoredPlanner

  init(container: ModelContainer) throws {
    context = ModelContext(container)
    context.autosaveEnabled = false
    if let existing = try context.fetch(FetchDescriptor<StoredPlanner>()).first {
      guard existing.schemaVersion == 1 else {
        throw StoreError.validation(
          "Unsupported saved-data version. Update the app before opening this planner.")
      }
      record = existing
      state = try JSONDecoder().decode(PlannerState.self, from: existing.payload)
    } else {
      let initialState = PlannerState()
      record = StoredPlanner(payload: try JSONEncoder().encode(initialState))
      state = initialState
      context.insert(record)
      try context.save()
    }
  }

  func planningContext() -> PlanningContext {
    PlanningContext(start: .now, timeZoneID: state.timeZoneID)
  }

  var undoableStudyLog: StudyLogEntry? {
    guard let entry = state.latestStudyLog, restorationIndex(for: entry) != nil else { return nil }
    return entry
  }

  @discardableResult
  func recordStudyProgress(taskID: UUID, minutes: Int, revision: Int) throws -> StudyLogEntry {
    var input = state.input
    guard revision == state.revision,
      let index = input.tasks.firstIndex(where: { $0.id == taskID }),
      minutes > 0, minutes <= input.tasks[index].remainingMinutes
    else {
      throw StoreError.validation("The workload changed. Review the current task before logging time.")
    }
    let task = input.tasks[index]
    let courseName = input.courses.first { $0.id == task.courseID }?.name
    input.tasks[index].remainingMinutes -= minutes
    var updated = try stateUpdatingInput(input)
    let entry = StudyLogEntry(
      taskTitle: task.title, courseName: courseName, loggedAt: .now, minutes: minutes,
      taskID: taskID, savedRevision: updated.revision)
    updated.appendStudyLog(entry)
    try commit(updated)
    return entry
  }

  func undoStudyProgress(entryID: UUID) throws {
    guard let entry = state.latestStudyLog, entry.id == entryID,
      let index = restorationIndex(for: entry)
    else {
      throw StoreError.validation("This entry can’t be undone because the planner has changed.")
    }
    var input = state.input
    input.tasks[index].remainingMinutes += entry.minutes
    var updated = try stateUpdatingInput(input)
    updated.removeLatestStudyLog()
    try commit(updated)
  }

  private func restorationIndex(for entry: StudyLogEntry) -> Int? {
    guard entry.savedRevision == state.revision, let taskID = entry.taskID,
      let index = state.input.tasks.firstIndex(where: { $0.id == taskID })
    else { return nil }
    let task = state.input.tasks[index]
    guard entry.minutes > 0, entry.minutes <= task.estimatedMinutes,
      task.remainingMinutes >= 0, task.remainingMinutes <= task.estimatedMinutes - entry.minutes
    else { return nil }
    return index
  }

  func save(input: PlannerInput) throws {
    try commit(stateUpdatingInput(input))
  }

  private func stateUpdatingInput(_ input: PlannerInput) throws -> PlannerState {
    let errors = Scheduler.validate(input, context: planningContext())
    guard errors.isEmpty else { throw StoreError.validation(errors.joined(separator: "\n")) }
    var updated = state
    updated.input = input
    updated.revision += 1
    return updated
  }

  func approve(_ report: SchedulerReport, input: PlannerInput, revision: Int) throws {
    guard revision == state.revision, input == state.input,
      report.context.timeZoneID == state.timeZoneID,
      report.context.isOnPlanningDay(.now)
    else {
      throw StoreError.validation("This preview is outdated. Generate a new preview.")
    }
    guard report.status != .invalidInput else {
      throw StoreError.validation(report.explanations.joined(separator: "\n"))
    }
    var updated = state
    updated.approvedPlan = ApprovedPlan(
      input: state.input, report: report, revision: state.revision)
    try commit(updated)
  }

  func apply(_ scenario: ScenarioDraft) throws { try commit(scenario.applying(to: state)) }

  func setTimeZone(_ identifier: String) throws {
    guard TimeZone(identifier: identifier) != nil else {
      throw StoreError.validation("Invalid time zone.")
    }
    var updated = state
    updated.timeZoneID = identifier
    updated.revision += 1
    try commit(updated)
  }

  private func commit(_ updated: PlannerState) throws {
    let previous = record.payload
    record.payload = try JSONEncoder().encode(updated)
    do {
      try context.save()
      state = updated
    } catch {
      record.payload = previous
      throw error
    }
  }
}

enum StoreError: LocalizedError {
  case validation(String)
  var errorDescription: String? { if case .validation(let message) = self { message } else { nil } }
}
