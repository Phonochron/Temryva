import StudyPlannerCore
import SwiftUI

struct StudyHistoryView: View {
  private struct Day: Identifiable {
    var id: Date { date }
    let date: Date
    let entries: [StudyLogEntry]
  }

  private let calendar: Calendar
  let store: PlannerStore
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @State private var error: String?
  @State private var restoredMinutes: Int?

  init(store: PlannerStore, timeZone: TimeZone) {
    self.store = store
    var calendar = Calendar.current
    calendar.timeZone = timeZone
    self.calendar = calendar
  }

  var body: some View {
    let days = groupedDays
    let undoableID = store.undoableStudyLog?.id
    List {
      if let restoredMinutes {
        Section {
          Label("\(restoredMinutes) min restored", systemImage: "checkmark.circle")
            .font(.subheadline.weight(.semibold))
        }
        .transition(.opacity)
      }
      if days.isEmpty {
        ContentUnavailableView(
          "No study sessions yet", systemImage: "list.bullet.rectangle",
          description: Text("Log a session from Today to see it here.")
        )
        .listRowBackground(Color.clear)
      } else {
        weeklySummary(days: days)
        ForEach(days) { day in
          Section {
            ForEach(day.entries) { entry in
              StudyHistoryRow(entry: entry)
              if entry.id == undoableID {
                Button("Undo latest log") { undo(entry) }
                  .font(.subheadline.weight(.medium))
                  .foregroundStyle(.secondary)
              }
            }
          } header: {
            Text(day.date, format: dayFormat)
          }
        }
      }
    }
    .modifier(PlannerSurface())
    .navigationTitle("Study History")
    .navigationBarTitleDisplayMode(.large)
    .alert("Unable to undo log", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
      Button("OK") { error = nil }
    } message: {
      Text(error ?? "")
    }
  }

  private var groupedDays: [Day] {
    Dictionary(grouping: store.state.studyHistory) { calendar.startOfDay(for: $0.loggedAt) }
      .map { Day(date: $0.key, entries: $0.value.sorted { $0.loggedAt > $1.loggedAt }) }
      .sorted { $0.date > $1.date }
  }

  private func undo(_ entry: StudyLogEntry) {
    do {
      try withAnimation(reduceMotion ? nil : PlannerAppearance.feedback) {
        try store.undoStudyProgress(entryID: entry.id)
        restoredMinutes = entry.minutes
      }
    } catch {
      self.error = error.localizedDescription
    }
  }

  private func weeklySummary(days: [Day]) -> some View {
    Section {
      TimelineView(.everyMinute) { timeline in
        let minutes = minutesThisWeek(on: timeline.date, days: days)
        VStack(alignment: .leading, spacing: 5) {
          Text("This week")
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(.secondary)
          Text("\(minutes) min studied")
            .font(.system(.title, design: .serif).monospacedDigit())
            .foregroundStyle(PlannerAppearance.accent)
            .contentTransition(reduceMotion ? .identity : .numericText())
            .animation(reduceMotion ? nil : PlannerAppearance.feedback, value: minutes)
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(.vertical, 8)
        .accessibilityElement(children: .combine)
      }
    }
    .listRowBackground(PlannerAppearance.sessionSurface)
  }

  private func minutesThisWeek(on referenceDate: Date, days: [Day]) -> Int {
    guard let week = calendar.dateInterval(of: .weekOfYear, for: referenceDate) else { return 0 }
    return days.lazy
      .prefix(while: { $0.date >= week.start })
      .filter { $0.date < week.end }
      .reduce(0) { total, day in total + day.entries.reduce(0) { $0 + $1.minutes } }
  }

  private var dayFormat: Date.FormatStyle {
    var format = Date.FormatStyle.dateTime.weekday(.wide).month(.abbreviated).day().year()
    format.calendar = calendar
    format.timeZone = calendar.timeZone
    return format
  }
}

private struct StudyHistoryRow: View {
  let entry: StudyLogEntry
  @Environment(\.dynamicTypeSize) private var typeSize

  var body: some View {
    let layout = typeSize.isAccessibilitySize
      ? AnyLayout(VStackLayout(alignment: .leading, spacing: 6))
      : AnyLayout(HStackLayout(alignment: .top, spacing: 12))
    layout {
      VStack(alignment: .leading, spacing: 4) {
        Text(entry.taskTitle).font(.headline)
        if let courseName = entry.courseName {
          Text(courseName).font(.subheadline).foregroundStyle(.secondary)
        }
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      Text("\(entry.minutes) min")
        .font(.subheadline.weight(.medium).monospacedDigit())
        .foregroundStyle(.secondary)
        .fixedSize(horizontal: true, vertical: false)
    }
    .padding(.vertical, 4)
    .accessibilityElement(children: .combine)
  }
}
