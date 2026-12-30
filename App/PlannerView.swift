import StudyPlannerCore
import SwiftUI

struct PlannerView: View {
  private enum Destination: Hashable { case today, plan, workload }

  private struct PreviewRequest: Sendable {
    let id = UUID()
    let input: PlannerInput
    let context: PlanningContext
    let revision: Int
  }

  private struct Preview {
    let request: PreviewRequest
    let report: SchedulerReport
  }

  let store: PlannerStore
  @State private var destination = Destination.today
  @State private var editor: WorkloadSection?
  @State private var showsSettings = false
  @State private var showsQuickTask = false
  @State private var request: PreviewRequest?
  @State private var preview: Preview?
  @State private var error: String?

  private var timeZone: TimeZone { TimeZone(identifier: store.state.timeZoneID) ?? .current }

  var body: some View {
    TabView(selection: $destination) {
      NavigationStack {
        today
          .navigationTitle("Today")
          .navigationBarTitleDisplayMode(.large)
          .toolbar {
            settingsButton
            ToolbarItem(placement: .topBarTrailing) {
              Button("Add task", systemImage: "plus") { openQuickTask() }
            }
          }
      }
      .tabItem { Label("Today", systemImage: "sun.max") }
      .tag(Destination.today)
      NavigationStack {
        plan
          .navigationTitle("Plan")
          .navigationBarTitleDisplayMode(.inline)
          .toolbar { settingsButton }
      }
      .tabItem { Label("Plan", systemImage: "calendar") }
      .tag(Destination.plan)
      NavigationStack {
        workload
          .navigationTitle("Workload")
          .navigationBarTitleDisplayMode(.large)
          .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
              Button("Add task", systemImage: "plus") { openQuickTask() }
            }
          }
      }
      .tabItem { Label("Workload", systemImage: "tray") }
      .tag(Destination.workload)
    }
    .tint(PlannerAppearance.ink)
    .environment(\.timeZone, timeZone)
    .onChange(of: store.state.revision) {
      request = nil
      preview = nil
    }
    .task(id: request?.id) {
      guard let work = request else { return }
      let calculation = Task.detached(priority: .userInitiated) {
        Scheduler.generate(work.input, context: work.context)
      }
      let report = await calculation.value
      guard !Task.isCancelled, request?.id == work.id, store.state.revision == work.revision else { return }
      preview = Preview(request: work, report: report)
      request = nil
    }
    .sheet(item: $editor) { section in
      InputEditor(input: store.state.input, section: section) { try store.save(input: $0) }
    }
    .sheet(isPresented: $showsSettings) { PlannerSettings(store: store) }
    .sheet(isPresented: $showsQuickTask) { QuickTaskEditor(store: store) }
    .alert(
      "Unable to update planner",
      isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })
    ) {
      Button("OK") { error = nil }
    } message: {
      Text(error ?? "")
    }
  }

  private var settingsButton: some ToolbarContent {
    ToolbarItem(placement: .topBarTrailing) {
      Button("Settings", systemImage: "gearshape") { showsSettings = true }
    }
  }

  private var today: some View {
    TimelineView(.everyMinute) { timeline in
      List {
        let approved = store.state.approvedPlan
        let current = approved.flatMap { isCurrent($0, now: timeline.date) ? $0 : nil }
        Text(timeline.date, format: dateFormat)
          .font(.subheadline)
          .foregroundStyle(.secondary)
          .modifier(PlannerTitleRow())
        let upcoming = current?.report.sessions.filter { $0.end > timeline.date } ?? []
        if let current, let session = upcoming.first,
          let task = current.input.tasks.first(where: { $0.id == session.taskID }) {
          Section {
            VStack(alignment: .leading, spacing: 8) {
              Text(session.start <= timeline.date ? "In progress" : "Up next")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
              Text(task.title)
                .font(.system(.title, design: .serif))
                .accessibilityAddTraits(.isHeader)
              if let course = current.input.courses.first(where: { $0.id == task.courseID }) {
                Text(course.name).foregroundStyle(.secondary)
              }
              Divider()
                .accessibilityHidden(true)
              Text("\(session.start.formatted(timeFormat)) – \(session.end.formatted(timeFormat))")
                .font(.title3.monospacedDigit())
              Text("\(session.start.formatted(dateFormat)) · \(session.minutes) min")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 12)
          }
          .listRowBackground(PlannerAppearance.sessionSurface)
          if upcoming.count > 1 {
            Section("Later") {
              ForEach(upcoming.dropFirst().prefix(2)) { item in
                VStack(alignment: .leading, spacing: 3) {
                  Text(current.input.tasks.first { $0.id == item.taskID }?.title ?? "Study session")
                    .font(.headline)
                  Text("\(item.start.formatted(dateFormat)) · \(item.start.formatted(timeFormat))")
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(.secondary)
                }
                .accessibilityElement(children: .combine)
              }
            }
          }
        } else {
          Section {
            Text(todayMessage(hasPlan: approved != nil, current: current != nil))
              .foregroundStyle(.secondary)
            if store.state.input.courses.isEmpty {
              Button("Add your first course", systemImage: "plus") { editor = .courses }
            } else {
              Button("Open plan") { destination = .plan }
            }
          }
        }
        if let report = current?.report, report.requiredMinutes > 0 {
          Section("Plan coverage") {
            LabeledContent("Scheduled", value: "\(report.scheduledMinutes) of \(report.requiredMinutes) min")
            ProgressView(value: Double(report.scheduledMinutes), total: Double(report.requiredMinutes))
              .tint(PlannerAppearance.accent)
              .accessibilityLabel("Scheduled workload")
            LabeledContent("Unscheduled", value: "\(report.unscheduledMinutes) min")
            Button("Open plan") { destination = .plan }
              .tint(PlannerAppearance.accent)
          }
        }
      }
      .modifier(PlannerSurface())
    }
  }

  private var plan: some View {
    List {
      PlannerTitle(title: "Next 14 days", identifier: "study-plan-heading")
        .modifier(PlannerTitleRow())
      Section {
        Button {
          request = PreviewRequest(
            input: store.state.input, context: store.planningContext(), revision: store.state.revision)
        } label: {
          Text("Generate 14-day preview")
            .modifier(PlannerActionLabel())
        }
        .buttonStyle(.borderedProminent)
        .tint(PlannerAppearance.accent)
        .disabled(request != nil)
        if request != nil { ProgressView("Generating preview") }
        NavigationLink {
          ScenarioView(store: store)
        } label: {
          Label("What-if", systemImage: "slider.horizontal.3")
        }
        Button("Manage tasks and availability", systemImage: "square.and.pencil") { editor = .all }
      }
      if let preview {
        Section("Preview actions") {
          Button("Approve this plan") {
            do {
              try store.approve(preview.report, input: preview.request.input, revision: preview.request.revision)
              self.preview = nil
            } catch { self.error = error.localizedDescription }
          }
          .disabled(preview.report.status == .invalidInput || request != nil)
          Button("Discard preview", role: .cancel) {
            request = nil
            self.preview = nil
          }
        }
        ReportView(report: preview.report, input: preview.request.input, stateLabel: "Preview · Unsaved")
      } else if let approved = store.state.approvedPlan {
        if !isCurrent(approved, now: .now) {
          Section {
            PlannerStatus(
              title: "This schedule is outdated. Generate a new preview.",
              symbol: "clock.badge.exclamationmark")
          }
        }
        ReportView(report: approved.report, input: approved.input, stateLabel: "Approved plan")
      } else {
        Section {
          Text("Generate a preview to see what fits. Approval saves the schedule.")
            .foregroundStyle(.secondary)
        }
      }
    }
    .modifier(PlannerSurface())
  }

  private var workload: some View {
    List {
      let pending = store.state.input.tasks.filter { !$0.isComplete }.sorted { $0.deadline < $1.deadline }
      Text("\(pending.count) pending")
        .font(.subheadline)
        .foregroundStyle(.secondary)
        .modifier(PlannerTitleRow())
      if !pending.isEmpty {
        Section("Due next") {
          ForEach(pending.prefix(3)) { task in
            VStack(alignment: .leading, spacing: 3) {
              Text(task.title).font(.headline)
              Text("\(task.deadline.formatted(dateFormat)) · \(task.remainingMinutes) min left")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            }
            .accessibilityElement(children: .combine)
          }
        }
      }
      Section("Academic work") {
        workloadRow("Tasks", symbol: "checklist", section: .tasks,
                    detail: "\(pending.count) pending")
        workloadRow("Courses", symbol: "books.vertical", section: .courses,
                    detail: "\(store.state.input.courses.count) courses")
      }
      Section("Study time") {
        workloadRow("Weekly availability", symbol: "clock", section: .availability,
                    detail: "\(store.state.input.availability.count) study windows")
        workloadRow("Fixed commitments", symbol: "calendar.badge.clock", section: .commitments,
                    detail: "\(store.state.input.commitments.count) commitments")
      }
    }
    .modifier(PlannerSurface())
  }

  private func workloadRow(
    _ title: String, symbol: String, section: WorkloadSection, detail: String
  ) -> some View {
    Button {
      editor = section
    } label: {
      Label {
        VStack(alignment: .leading, spacing: 4) {
          Text(title).foregroundStyle(.primary)
          Text(detail).font(.subheadline).foregroundStyle(.secondary)
        }
      } icon: {
        Image(systemName: symbol)
      }
    }
    .accessibilityIdentifier("workload-\(section)")
  }

  private func isCurrent(_ plan: ApprovedPlan, now: Date) -> Bool {
    !plan.isStale(input: store.state.input, timeZoneID: store.state.timeZoneID)
      && plan.report.context.isOnPlanningDay(now)
  }

  private var dateFormat: Date.FormatStyle {
    var style = Date.FormatStyle.dateTime.weekday(.wide).day().month(.wide)
    style.timeZone = timeZone
    return style
  }

  private var timeFormat: Date.FormatStyle {
    var style = Date.FormatStyle.dateTime.hour().minute()
    style.timeZone = timeZone
    return style
  }

  private func openQuickTask() {
    if store.state.input.courses.isEmpty {
      editor = .courses
    } else {
      showsQuickTask = true
    }
  }

  private func todayMessage(hasPlan: Bool, current: Bool) -> String {
    if current { return "No upcoming study sessions." }
    if hasPlan { return "Your approved plan needs a refresh." }
    return "Add your workload, then approve a plan to see your next session here."
  }
}

private struct PlannerSettings: View {
  @Environment(\.dismiss) private var dismiss
  let store: PlannerStore
  @State private var error: String?

  var body: some View {
    NavigationStack {
      Form {
        Section("Planning time zone") {
          Picker(
            "Time zone",
            selection: Binding(
              get: { store.state.timeZoneID },
              set: { zone in
                do { try store.setTimeZone(zone) }
                catch { self.error = error.localizedDescription }
              })
          ) {
            ForEach(TimeZone.knownTimeZoneIdentifiers, id: .self) { Text($0).tag($0) }
          }
        }
        Section("Scheduling rules") {
          Text("Plans span 14 local days, with the earliest deadlines first. Priority breaks deadline ties.")
          Text("Sessions last 30–60 minutes. Shorter work stays unscheduled.")
        }
        Section("Privacy") {
          Text("Saved locally on this device. No account or cloud service is required.")
        }
      }
      .navigationTitle("Settings")
      .toolbar {
        ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
      }
      .alert(
        "Unable to set time zone",
        isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })
      ) {
        Button("OK") { error = nil }
      } message: {
        Text(error ?? "")
      }
    }
  }
}
