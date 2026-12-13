import StudyPlannerCore
import SwiftUI

struct ReportView: View {
  let report: SchedulerReport
  let input: PlannerInput
  var stateLabel = "Scenario preview"
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @State private var visibleProgress = 0.0

  private var status: (title: String, symbol: String, color: Color) {
    switch report.status {
    case .fullyScheduled:
      return (input.tasks.allSatisfy(\.isComplete) ? "No tasks to schedule." : "Fully Scheduled",
              "checkmark.circle", FieldNotes.success)
    case .overCapacity: return ("Over Capacity", "exclamationmark.triangle", FieldNotes.warning)
    case .needsAdjustment: return ("Needs Adjustment", "slider.horizontal.3", FieldNotes.warning)
    case .invalidInput: return ("Invalid Input", "exclamationmark.octagon", FieldNotes.error)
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
      FieldNotesStatus(title: status.title, symbol: status.symbol, color: status.color)
      LabeledContent("Available", value: "\(report.availableMinutes) min")
      LabeledContent("Required within horizon", value: "\(report.requiredMinutes) min")
      LabeledContent("Scheduled", value: "\(report.scheduledMinutes) min")
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Scheduled")
        .accessibilityValue("\(report.scheduledMinutes) min")
        .accessibilityIdentifier("report-scheduled-minutes")
        .monospacedDigit()
      if report.requiredMinutes > 0 && report.status != .invalidInput {
        ProgressView(value: reduceMotion ? progress : visibleProgress)
          .tint(FieldNotes.primary)
          .accessibilityHidden(true)
          .onAppear { updateProgress() }
          .onChange(of: progress) { updateProgress() }
      }
      LabeledContent("Unscheduled", value: "\(report.unscheduledMinutes) min")
      LabeledContent("Fully scheduled tasks", value: "\(report.fullyScheduledTasks)")
      LabeledContent("Tasks at risk", value: "\(report.atRiskTasks)")
      LabeledContent("Outside horizon", value: "\(report.outsideHorizonTasks)")
      LabeledContent("Time zone", value: report.context.timeZoneID)
      Text("\(display(report.context.start)) – \(display(report.horizonEnd))")
        .font(.footnote)
        .foregroundStyle(FieldNotes.secondary)
        .accessibilityLabel("Planning period: \(display(report.context.start)) to \(display(report.horizonEnd))")
    } header: {
      VStack(alignment: .leading, spacing: 4) {
        Text("Feasibility")
        Text(stateLabel).font(.caption.weight(.semibold)).foregroundStyle(FieldNotes.primary)
      }
    }
    .listRowBackground(FieldNotes.surface)
    if !report.explanations.isEmpty {
      Section("Explanation") {
        ForEach(Array(report.explanations.enumerated()), id: \.offset) { _, text in Text(text) }
      }
      .listRowBackground(FieldNotes.surface)
    }
    if report.sessions.isEmpty {
      Section("Study sessions") {
        Text("No study sessions.").foregroundStyle(FieldNotes.secondary)
      }
      .listRowBackground(FieldNotes.surface)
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
        .listRowBackground(FieldNotes.surface)
      }
    }
  }

  private func updateProgress() {
    withAnimation(reduceMotion ? nil : .easeOut(duration: 0.44)) {
      visibleProgress = progress
    }
  }

  private func sessionRow(_ session: StudySession) -> some View {
    let task = input.tasks.first { $0.id == session.taskID }
    let course = input.courses.first { $0.id == task?.courseID }
    return HStack(alignment: .top, spacing: 12) {
      Image(systemName: "clock").foregroundStyle(FieldNotes.primary).accessibilityHidden(true)
      VStack(alignment: .leading, spacing: 4) {
        Text(task?.title ?? "Removed task").font(.headline)
        if let course { Text(course.name).foregroundStyle(FieldNotes.secondary) }
        Text("\(display(session.start, dateStyle: .none)) to \(display(session.end, dateStyle: .none)) · \(session.minutes) min")
          .font(.subheadline.monospacedDigit())
          .foregroundStyle(FieldNotes.secondary)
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
