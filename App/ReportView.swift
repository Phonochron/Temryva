import StudyPlannerCore
import SwiftUI

struct ReportView: View {
  let report: SchedulerReport
  let input: PlannerInput
  var stateLabel = "Scenario preview"
  var availabilityStore: PlannerStore? = nil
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
      LabeledContent("Available", value: "\(report.availableMinutes) min")
      LabeledContent("Required within horizon", value: "\(report.requiredMinutes) min")
      LabeledContent("Fully scheduled tasks", value: "\(report.fullyScheduledTasks)")
      LabeledContent("Tasks at risk", value: "\(report.atRiskTasks)")
      LabeledContent("Outside horizon", value: "\(report.outsideHorizonTasks)")
      LabeledContent("Time zone", value: report.context.timeZoneID)
      Text("\(display(report.context.start)) – \(display(report.horizonEnd))")
        .font(.footnote)
        .foregroundStyle(.secondary)
        .accessibilityLabel("Planning period: \(display(report.context.start)) to \(display(report.horizonEnd))")
    } header: {
      VStack(alignment: .leading, spacing: 4) {
        Text("Feasibility")
        Text(stateLabel).font(.caption.weight(.semibold)).foregroundStyle(.secondary)
      }
    }
    if let availabilityStore, let gap = report.nextDeadlineShortfall {
      shortfallSection(gap, store: availabilityStore)
    }
    if !report.explanations.isEmpty {
      Section("Explanation") {
        ForEach(Array(report.explanations.enumerated()), id: \.offset) { _, text in Text(text) }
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

  private func shortfallSection(_ gap: DeadlineShortfall, store: PlannerStore) -> some View {
    let scheduled = Dictionary(grouping: report.sessions, by: \.taskID)
      .mapValues { $0.reduce(0) { $0 + $1.minutes } }
    let affected = input.tasks.filter {
      $0.deadline > report.context.start && $0.deadline <= gap.deadline
        && $0.remainingMinutes > scheduled[$0.id, default: 0]
    }.sorted { $0.deadline < $1.deadline }

    return Section("Deadline Gap") {
      VStack(alignment: .leading, spacing: 6) {
        Text("At least \(gap.minutes) min short")
          .font(.system(.title2, design: .serif).monospacedDigit())
          .accessibilityAddTraits(.isHeader)
        Text("By \(display(gap.deadline))")
          .font(.subheadline)
          .foregroundStyle(.secondary)
      }
      .fixedSize(horizontal: false, vertical: true)

      ForEach(affected.prefix(3)) { task in
        VStack(alignment: .leading, spacing: 4) {
          Text(task.title).font(.headline)
          Text("\(task.remainingMinutes - scheduled[task.id, default: 0]) min unscheduled")
            .font(.subheadline)
            .foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
      }
      if affected.count > 3 {
        Text("See Explanation for the other affected tasks.")
          .font(.subheadline)
          .foregroundStyle(.secondary)
      }
      NavigationLink {
        ScenarioView(store: store, availabilityContext: report.context)
      } label: {
        Label("Explore in Plan Lab", systemImage: "clock.badge.plus")
          .foregroundStyle(PlannerAppearance.accent)
      }
    }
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
