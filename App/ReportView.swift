import StudyPlannerCore
import SwiftUI

struct DeadlineGuidance {
  let gap: DeadlineShortfall
  let context: PlanningContext
  let tasks: [AcademicTask]
  let remainingByTask: [UUID: Int]

  init?(report: SchedulerReport, input: PlannerInput) {
    guard let gap = report.nextDeadlineShortfall else { return nil }
    self.gap = gap
    context = report.context
    let placed = Self.scheduledByTask(report)
    tasks = input.tasks.filter {
      $0.deadline > report.context.start && $0.deadline <= gap.deadline
        && $0.remainingMinutes > placed[$0.id, default: 0]
    }.sorted { ($0.deadline, $0.id.uuidString) < ($1.deadline, $1.id.uuidString) }
    guard !tasks.isEmpty else { return nil }
    remainingByTask = Dictionary(uniqueKeysWithValues: tasks.map {
      ($0.id, $0.remainingMinutes - placed[$0.id, default: 0])
    })
  }

  var title: String {
    tasks.count == 1 ? "\(tasks[0].title) needs study time" : "Upcoming tasks need study time"
  }

  var deadlineLabel: String { displayDeadline(gap.deadline) }
  var firstTaskDeadlineLabel: String { displayDeadline(tasks[0].deadline) }

  func displayDeadline(_ date: Date) -> String {
    var format = Date.FormatStyle.dateTime.weekday(.abbreviated).day().month(.abbreviated)
      .hour().minute()
    format.timeZone = TimeZone(identifier: context.timeZoneID) ?? .gmt
    return date.formatted(format)
  }

  func minutesStillUnscheduled(in report: SchedulerReport) -> Int {
    let placed = Self.scheduledByTask(report)
    return tasks.reduce(0) { $0 + max(0, $1.remainingMinutes - placed[$1.id, default: 0]) }
  }

  private static func scheduledByTask(_ report: SchedulerReport) -> [UUID: Int] {
    report.sessions.reduce(into: [:]) { $0[$1.taskID, default: 0] += $1.minutes }
  }
}

struct DeadlineGapSummary: View {
  let guidance: DeadlineGuidance
  var compact = false

  var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      Label("Deadline Gap", systemImage: "clock.badge.exclamationmark")
        .font(.subheadline.weight(.semibold))
        .foregroundStyle(PlannerAppearance.accent)
      Text(guidance.title)
        .font(.system(.title2, design: .serif))
        .accessibilityAddTraits(.isHeader)
      Text("Due by \(guidance.deadlineLabel)")
        .font(.subheadline)
        .foregroundStyle(.secondary)
      if !compact {
        if let available = guidance.gap.availableMinutes {
          Text("\(available) min free for \(available + guidance.gap.minutes) min of work due by then.")
            .font(.subheadline)
        }
        Text("At least \(guidance.gap.minutes) min more needed. Each session needs at least \(guidance.context.minimumSessionMinutes) min.")
          .font(.subheadline)
          .foregroundStyle(.secondary)
        ForEach(guidance.tasks.prefix(3)) { task in
          let minutes = guidance.remainingByTask[task.id, default: 0]
          VStack(alignment: .leading, spacing: 3) {
            Text(guidance.tasks.count == 1 ? "\(minutes) min unscheduled" :
                  "\(task.title) · \(minutes) min unscheduled")
            if task.deadline < guidance.gap.deadline {
              Text("Due \(guidance.displayDeadline(task.deadline))")
                .foregroundStyle(.secondary)
            }
          }
            .font(.footnote.weight(.medium))
            .accessibilityElement(children: .combine)
        }
        if guidance.tasks.count > 3 {
          Text("See Plan details for the full breakdown.")
            .font(.footnote)
            .foregroundStyle(.secondary)
        }
      }
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .fixedSize(horizontal: false, vertical: true)
    .padding(.vertical, 8)
  }
}

struct ReportView: View {
  let report: SchedulerReport
  let input: PlannerInput
  var stateLabel = "Scenario preview"
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @State private var visibleProgress = 0.0

  private var status: (title: String, symbol: String) {
    switch report.status {
    case .fullyScheduled:
      return (input.tasks.allSatisfy(\.isComplete) ? "No tasks to schedule." : "Fully Scheduled",
              "checkmark.circle")
    case .overCapacity: return ("Over Capacity", "exclamationmark.triangle")
    case .needsAdjustment: return ("Needs Adjustment", "slider.horizontal.3")
    case .invalidInput: return ("Invalid Input", "exclamationmark.octagon")
    }
  }

  private var progress: Double {
    guard report.status != .invalidInput, report.requiredMinutes > 0 else { return 0 }
    return min(1, max(0, Double(report.scheduledMinutes) / Double(report.requiredMinutes)))
  }

  private var planningCalendar: Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: report.context.timeZoneID) ?? .gmt
    return calendar
  }

  var body: some View {
    Section {
      PlannerStatus(title: status.title, symbol: status.symbol)
      LabeledContent("Scheduled", value: "\(report.scheduledMinutes) min")
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Scheduled")
        .accessibilityValue("\(report.scheduledMinutes) min")
        .accessibilityIdentifier("report-scheduled-minutes")
        .monospacedDigit()
      if report.requiredMinutes > 0 && report.status != .invalidInput {
        ProgressView(value: reduceMotion ? progress : visibleProgress)
          .tint(PlannerAppearance.accent)
          .accessibilityHidden(true)
          .onAppear { updateProgress() }
          .onChange(of: progress) { updateProgress() }
      }
      LabeledContent("Unscheduled", value: "\(report.unscheduledMinutes) min")
      DisclosureGroup("Plan details") {
        LabeledContent("Available over 14 days", value: "\(report.availableMinutes) min")
        LabeledContent("Work included", value: "\(report.requiredMinutes) min")
        LabeledContent("Fully scheduled tasks", value: "\(report.fullyScheduledTasks)")
        LabeledContent("Tasks at risk", value: "\(report.atRiskTasks)")
        LabeledContent("Outside horizon", value: "\(report.outsideHorizonTasks)")
        LabeledContent("Time zone", value: report.context.timeZoneID)
        Text("\(display(report.context.start)) – \(display(report.horizonEnd))")
          .accessibilityLabel("Planning period: \(display(report.context.start)) to \(display(report.horizonEnd))")
        ForEach(Array(report.explanations.enumerated()), id: \.offset) { _, text in
          Text(displayExplanation(text))
            .font(.subheadline)
        }
      }
    } header: {
      VStack(alignment: .leading, spacing: 4) {
        Text("Feasibility")
        Text(stateLabel).font(.caption.weight(.semibold)).foregroundStyle(.secondary)
      }
    }
    if report.sessions.isEmpty {
      Section("Study sessions") {
        Text("No study sessions.").foregroundStyle(.secondary)
      }
    } else {
      let byDay = Dictionary(grouping: report.sessions) {
        planningCalendar.startOfDay(for: $0.start)
      }
      ForEach(byDay.keys.sorted(), id: \.self) { day in
        Section("Study sessions · \(display(day, time: false))") {
          ForEach((byDay[day] ?? []).sorted { $0.start < $1.start }) { session in
            sessionRow(session)
          }
        }
      }
    }
  }

  private func displayExplanation(_ text: String) -> String {
    guard text.hasPrefix("By "), let delimiter = text.range(of: ", required work "),
      let date = ISO8601DateFormatter().date(from: String(text[..<delimiter.lowerBound].dropFirst(3)))
    else { return text }
    return "By \(display(date))" + text[delimiter.lowerBound...]
  }

  private func updateProgress() {
    withAnimation(reduceMotion ? nil : PlannerAppearance.feedback) {
      visibleProgress = progress
    }
  }

  private func sessionRow(_ session: StudySession) -> some View {
    let task = input.tasks.first { $0.id == session.taskID }
    let course = input.courses.first { $0.id == task?.courseID }
    return HStack(alignment: .top, spacing: 12) {
      Image(systemName: "clock").foregroundStyle(.secondary).accessibilityHidden(true)
      VStack(alignment: .leading, spacing: 4) {
        Text(task?.title ?? "Removed task").font(.headline)
        if let course { Text(course.name).foregroundStyle(.secondary) }
        Text("\(display(session.start, dateStyle: .none)) to \(display(session.end, dateStyle: .none)) · \(session.minutes) min")
          .font(.subheadline.monospacedDigit())
          .foregroundStyle(.secondary)
      }
    }
    .accessibilityElement(children: .combine)
    .accessibilityIdentifier("study-session-\(session.id)")
  }

  private func display(
    _ date: Date, time: Bool = true, dateStyle: DateFormatter.Style = .medium
  ) -> String {
    let formatter = DateFormatter()
    formatter.dateStyle = dateStyle
    formatter.timeStyle = time ? .short : .none
    formatter.timeZone = planningCalendar.timeZone
    return formatter.string(from: date)
  }
}
