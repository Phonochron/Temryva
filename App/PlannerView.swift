import StudyPlannerCore
import SwiftUI

struct PlannerView: View {
  private enum Destination: Hashable { case today, plan, workload }

  private enum SetupStep: Int {
    case course = 0, task, availability, ready

    init(input: PlannerInput) {
      if input.courses.isEmpty { self = .course }
      else if input.tasks.allSatisfy(\.isComplete) { self = .task }
      else if input.availability.isEmpty { self = .availability }
      else { self = .ready }
    }

    var title: String {
      switch self {
      case .course: "Add a course"
      case .task: "Add your first task"
      case .availability: "Make time to study"
      case .ready: "Review your first plan"
      }
    }

    var detail: String {
      switch self {
      case .course: "Start with one subject you’re studying."
      case .task: "Give it a deadline and an estimate of the time it needs."
      case .availability: "Add a weekly study window that falls before your task’s deadline."
      case .ready: "See what fits in the next 14 days before you approve a schedule."
      }
    }

    var action: String {
      switch self {
      case .course: "Add course"
      case .task: "Add task"
      case .availability: "Set study time"
      case .ready: "Preview first plan"
      }
    }
  }

  private struct ProgressReceipt: Sendable {
    let id: UUID
    let title: String
    let logged: Int
    let remaining: Int
    let revision: Int
  }

  private struct PreviewRequest: Sendable {
    let id = UUID()
    let input: PlannerInput
    let context: PlanningContext
    let revision: Int
    var receipt: ProgressReceipt? = nil
  }

  private struct Preview {
    let request: PreviewRequest
    let report: SchedulerReport
  }

  let store: PlannerStore
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @State private var destination = Destination.today
  @State private var editor: WorkloadSection?
  @State private var showsSettings = false
  @State private var showsQuickTask = false
  @State private var request: PreviewRequest?
  @State private var preview: Preview?
  @State private var error: String?
  @State private var progressEntry: ProgressEntry?
  @State private var progressReceipt: ProgressReceipt?
  @State private var restoredMinutes: Int?

  private var timeZone: TimeZone { TimeZone(identifier: store.state.timeZoneID) ?? .current }
  private var activeProgressReview: ProgressReceipt? { request?.receipt ?? preview?.request.receipt }

  var body: some View {
    TabView(selection: $destination) {
      NavigationStack {
        today
          .navigationTitle("Today")
          .navigationBarTitleDisplayMode(.large)
          .toolbar {
            ToolbarItem(placement: .topBarLeading) {
              NavigationLink {
                StudyHistoryView(store: store, timeZone: timeZone)
              } label: {
                Label("Study History", systemImage: "list.bullet.rectangle")
              }
              .accessibilityIdentifier("study-history")
            }
            settingsButton
            if store.state.approvedPlan != nil {
              ToolbarItem(placement: .topBarTrailing) {
                Button("Add task", systemImage: "plus") { openQuickTask() }
              }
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
    .onChange(of: destination) { restoredMinutes = nil }
    .onChange(of: store.state.revision) {
      if let request, request.revision != store.state.revision { self.request = nil }
      if let preview, preview.request.revision != store.state.revision { self.preview = nil }
      if let progressReceipt, progressReceipt.revision != store.state.revision { self.progressReceipt = nil }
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
    .sheet(item: $progressEntry) { entry in
      StudyProgressSheet(entry: entry) { minutes in
        let saved = try store.recordStudyProgress(taskID: entry.task.id, minutes: minutes, revision: entry.revision)
        let receipt = ProgressReceipt(
          id: saved.id, title: entry.task.title, logged: minutes, remaining: entry.task.remainingMinutes - minutes,
          revision: store.state.revision)
        withAnimation(reduceMotion ? nil : PlannerAppearance.feedback) {
          restoredMinutes = nil
          progressReceipt = receipt
        }
      }
    }
    .sensoryFeedback(.success, trigger: progressReceipt?.id) { _, receipt in receipt != nil }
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
        let reviewedPreview = preview.flatMap { $0.report.context.isOnPlanningDay(timeline.date) ? $0 : nil }
        let todayGuidance = reviewedPreview.flatMap {
          deadlineGuidance($0.report, input: $0.request.input, now: timeline.date)
        } ?? current.flatMap {
          deadlineGuidance($0.report, input: $0.input, now: timeline.date)
        }
        Text(timeline.date, format: dateFormat)
          .font(.subheadline)
          .foregroundStyle(.secondary)
          .modifier(PlannerTitleRow())
        if let restoredMinutes {
          Section {
            Label("\(restoredMinutes) min restored", systemImage: "checkmark.circle")
              .font(.subheadline.weight(.semibold))
          }
          .transition(.opacity)
        }
        if let progressReceipt {
          Section {
            progressSummary(progressReceipt)
            Button("Preview updated plan") {
              startPreview(receipt: progressReceipt)
              destination = .plan
            }
            .tint(PlannerAppearance.accent)
            if store.undoableStudyLog?.id == progressReceipt.id {
              Button("Undo log") { undoLog(progressReceipt) }
                .foregroundStyle(.secondary)
            }
          }
          .transition(.opacity)
        }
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
            Button("Log a session", systemImage: "clock") {
              progressEntry = ProgressEntry(task: task, minutes: session.minutes, revision: store.state.revision)
            }
            .tint(PlannerAppearance.accent)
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
        } else if approved == nil, todayGuidance == nil {
          firstPlanSetup
        } else if progressReceipt == nil, todayGuidance == nil {
          Section {
            Text(todayMessage(hasPlan: approved != nil, current: current != nil))
              .foregroundStyle(.secondary)
            if store.state.input.courses.isEmpty {
              Button("Add your first course", systemImage: "plus") { editor = .courses }
            } else {
              Button(current == nil ? "Preview updated plan" : "Open plan") {
                if current == nil { startPreview() }
                destination = .plan
              }
            }
          }
        }
        if let todayGuidance {
          Section {
            DeadlineGapSummary(guidance: todayGuidance, compact: true)
            Button("Review deadline gap", systemImage: "calendar.badge.clock") {
              startPreview()
              destination = .plan
            }
            .tint(PlannerAppearance.accent)
            .accessibilityIdentifier("review-deadline-gap")
          }
          .listRowBackground(PlannerAppearance.sessionSurface)
        }
        if let report = current?.report, report.requiredMinutes > 0 {
          Section("Plan coverage") {
            LabeledContent("Scheduled", value: "\(report.scheduledMinutes) of \(report.requiredMinutes) min")
            ProgressView(value: Double(report.scheduledMinutes), total: Double(report.requiredMinutes))
              .tint(PlannerAppearance.accent)
              .accessibilityLabel("Scheduled workload")
            LabeledContent("Unscheduled", value: "\(report.unscheduledMinutes) min")
            if !upcoming.isEmpty, todayGuidance == nil {
              Button("Open plan") { destination = .plan }
                .tint(PlannerAppearance.accent)
            }
          }
        }
      }
      .modifier(PlannerSurface())
    }
  }

  private func undoLog(_ receipt: ProgressReceipt) {
    do {
      try withAnimation(reduceMotion ? nil : PlannerAppearance.feedback) {
        try store.undoStudyProgress(entryID: receipt.id)
        progressReceipt = nil
        restoredMinutes = receipt.logged
      }
    } catch {
      self.error = error.localizedDescription
    }
  }

  private var firstPlanSetup: some View {
    let step = SetupStep(input: store.state.input)
    return Section {
      VStack(alignment: .leading, spacing: 10) {
        Text("First Schedule")
          .font(.subheadline.weight(.semibold))
          .foregroundStyle(.secondary)
        Text(step.title)
          .font(.system(.title2, design: .serif))
          .accessibilityAddTraits(.isHeader)
        Text(step.detail)
          .font(.subheadline)
          .foregroundStyle(.secondary)
        ProgressView(value: Double(step.rawValue), total: 3)
          .tint(PlannerAppearance.accent)
          .accessibilityLabel("Plan setup")
          .accessibilityValue(step == .ready ? "All inputs added" : "\(step.rawValue) of 3 inputs added")
          .animation(reduceMotion ? nil : PlannerAppearance.feedback, value: step)
        Text(step == .ready ? "All inputs added" : "\(step.rawValue) of 3 inputs added")
          .font(.caption.monospacedDigit())
          .foregroundStyle(.secondary)
          .accessibilityHidden(true)
      }
      .fixedSize(horizontal: false, vertical: true)
      .padding(.vertical, 8)

      Button {
        switch step {
        case .course: editor = .courses
        case .task: openQuickTask()
        case .availability: editor = .availability
        case .ready:
          if request == nil, preview?.report.context.isOnPlanningDay(.now) != true { startPreview() }
          destination = .plan
        }
      } label: {
        Text(step.action)
          .modifier(PlannerActionLabel())
      }
      .buttonStyle(.borderedProminent)
      .tint(PlannerAppearance.accent)
      .accessibilityIdentifier("first-plan-setup-action")
    }
    .listRowBackground(PlannerAppearance.sessionSurface)
  }

  private var plan: some View {
    ScrollViewReader { scroll in
      planList
        .onChange(of: activeProgressReview?.id, initial: true) {
          if activeProgressReview != nil { scroll.scrollTo("progress-review-heading", anchor: .top) }
        }
        .onChange(of: preview?.request.id, initial: true) {
          guard preview != nil else { return }
          withAnimation(reduceMotion ? nil : PlannerAppearance.feedback) {
            scroll.scrollTo("plan-preview-start", anchor: .top)
          }
        }
    }
  }

  private var planList: some View {
    List {
      if let receipt = activeProgressReview {
        PlannerTitle(title: "Plan Refresh", identifier: "study-plan-heading")
          .modifier(PlannerTitleRow())
          .id("progress-review-heading")
        Section {
          progressSummary(receipt)
          Text("Your approved schedule changes only when you approve this preview.")
            .font(.subheadline)
            .foregroundStyle(.secondary)
          if request != nil { ProgressView("Updating preview") }
        }
      } else {
        PlannerTitle(title: "Next 14 days", identifier: "study-plan-heading")
          .modifier(PlannerTitleRow())
        Section {
          Button {
            startPreview()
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
            Label("Plan Lab", systemImage: "slider.horizontal.3")
          }
          Button("Manage tasks and availability", systemImage: "square.and.pencil") { editor = .all }
        }
      }
      if let preview {
        previewOutcome(preview)
        previewActions(preview)
        ReportView(report: preview.report, input: preview.request.input, stateLabel: "Preview · Unsaved")
      } else if request == nil, let approved = store.state.approvedPlan {
        if !isCurrent(approved, now: .now) {
          Section {
            PlannerStatus(
              title: "This schedule is outdated. Generate a new preview.",
              symbol: "clock.badge.exclamationmark")
          }
        }
        if isCurrent(approved, now: .now),
          let guidance = deadlineGuidance(approved.report, input: approved.input, now: .now) {
          deadlineGapSection(guidance, preview: false)
        }
        ReportView(report: approved.report, input: approved.input, stateLabel: "Approved plan")
      } else if request == nil {
        Section {
          Text("Generate a preview to see what fits. Approval saves the schedule.")
            .foregroundStyle(.secondary)
        }
      }
    }
    .modifier(PlannerSurface())
  }

  @ViewBuilder
  private func previewOutcome(_ preview: Preview) -> some View {
    let report = preview.report
    if let guidance = deadlineGuidance(report, input: preview.request.input, now: .now) {
      deadlineGapSection(guidance, preview: true)
    } else {
      Section {
        if report.status == .invalidInput {
          PlannerStatus(title: "Check your planner inputs", symbol: "exclamationmark.octagon")
            .id("plan-preview-start")
        } else {
          PlannerStatus(
            title: report.unscheduledMinutes == 0 ? "Preview ready" : "Some work still needs study time",
            symbol: report.unscheduledMinutes == 0 ? "calendar" : "clock.badge.exclamationmark")
            .id("plan-preview-start")
        }
      }
    }
  }

  private func previewActions(_ preview: Preview) -> some View {
    Section("Preview actions") {
      Button("Approve this plan") {
        do {
          try store.approve(preview.report, input: preview.request.input, revision: preview.request.revision)
          self.preview = nil
          progressReceipt = nil
        } catch { self.error = error.localizedDescription }
      }
      .disabled(preview.report.status == .invalidInput || request != nil)
      Button("Discard preview", role: .cancel) {
        request = nil
        self.preview = nil
      }
    }
  }

  private func deadlineGuidance(_ report: SchedulerReport, input: PlannerInput, now: Date) -> DeadlineGuidance? {
    guard report.context.isOnPlanningDay(now),
      let guidance = DeadlineGuidance(report: report, input: input), guidance.gap.deadline > now
    else { return nil }
    return guidance
  }

  private func deadlineGapSection(_ guidance: DeadlineGuidance, preview: Bool) -> some View {
    Section {
      DeadlineGapSummary(guidance: guidance)
        .id(preview ? "plan-preview-start" : "approved-deadline-gap")
      if preview {
        NavigationLink {
          ScenarioView(store: store, deadlineGuidance: guidance)
        } label: {
          Label("Add study time", systemImage: "clock.badge.plus")
            .font(.body.weight(.semibold))
            .foregroundStyle(PlannerAppearance.accent)
        }
        .accessibilityIdentifier("add-deadline-study-time")
      } else {
        Button("Review deadline gap", systemImage: "calendar.badge.clock") { startPreview() }
          .tint(PlannerAppearance.accent)
      }
    } header: {
      if preview { Text("Preview · Unsaved") }
    }
    .listRowBackground(PlannerAppearance.sessionSurface)
  }

  private func startPreview(receipt: ProgressReceipt? = nil) {
    preview = nil
    request = PreviewRequest(
      input: store.state.input, context: store.planningContext(), revision: store.state.revision,
      receipt: receipt)
  }

  private func progressSummary(_ receipt: ProgressReceipt) -> some View {
    VStack(alignment: .leading, spacing: 6) {
      Label("\(receipt.logged) min logged", systemImage: "checkmark.circle")
        .font(.subheadline.weight(.semibold))
        .foregroundStyle(PlannerAppearance.accent)
      Text(receipt.title)
        .font(.system(.title3, design: .serif))
        .accessibilityAddTraits(.isHeader)
      Text(receipt.remaining == 0 ? "Task complete" : "\(receipt.remaining) min remaining")
        .font(.subheadline.monospacedDigit())
        .foregroundStyle(.secondary)
    }
    .fixedSize(horizontal: false, vertical: true)
    .padding(.vertical, 6)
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

private struct ProgressEntry: Identifiable {
  var id: UUID { task.id }
  let task: AcademicTask
  let minutes: Int
  let revision: Int
}

private struct StudyProgressSheet: View {
  @Environment(\.dismiss) private var dismiss
  let entry: ProgressEntry
  let save: (Int) throws -> Void
  @State private var minutes: Int
  @State private var error: String?

  init(entry: ProgressEntry, save: @escaping (Int) throws -> Void) {
    self.entry = entry
    self.save = save
    _minutes = State(initialValue: min(entry.minutes, entry.task.remainingMinutes))
  }

  var body: some View {
    NavigationStack {
      Form {
        Section {
          Text(entry.task.title).font(.system(.title3, design: .serif))
          Stepper("Time studied: \(minutes) min", value: $minutes, in: 1...entry.task.remainingMinutes)
          LabeledContent("Remaining after save", value: "\(entry.task.remainingMinutes - minutes) min")
            .monospacedDigit()
        } footer: {
          Text("Your approved schedule stays saved. Review Plan when you’re ready to adjust it.")
        }
      }
      .navigationTitle("Study Log")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
        ToolbarItem(placement: .confirmationAction) {
          Button("Save") {
            do {
              try save(minutes)
              dismiss()
            } catch {
              self.error = error.localizedDescription
            }
          }
          .tint(PlannerAppearance.accent)
        }
      }
      .alert("Unable to log study time", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
        Button("OK") { error = nil }
      } message: {
        Text(error ?? "")
      }
    }
  }
}

private struct PlannerSettings: View {
  @Environment(\.dismiss) private var dismiss
  let store: PlannerStore
  @State private var error: String?

  private var timeZoneIdentifiers: [String] {
    TimeZone.knownTimeZoneIdentifiers
  }

  private var errorAlertPresented: Binding<Bool> {
    Binding(get: { error != nil }, set: { if !$0 { error = nil } })
  }

  var body: some View {
    NavigationStack {
      settingsForm
        .navigationTitle("Settings")
        .toolbar {
          ToolbarItem(placement: .confirmationAction) {
            Button("Done") { dismiss() }
          }
        }
        .alert("Unable to set time zone", isPresented: errorAlertPresented) {
          Button("OK") { error = nil }
        } message: {
          Text(error ?? "")
        }
    }
  }

  private var settingsForm: some View {
    Form {
      timeZoneSection
      schedulingRulesSection
      privacySection
    }
  }

  private var timeZoneSection: some View {
    Section("Planning time zone") {
      Picker("Time zone", selection: selectedTimeZone) {
        ForEach(timeZoneIdentifiers, id: \.self) { identifier in
          Text(identifier).tag(identifier)
        }
      }
    }
  }

  private var schedulingRulesSection: some View {
    Section("Scheduling rules") {
      Text("Plans span 14 local days, with the earliest deadlines first. Priority breaks deadline ties.")
      Text("Sessions last 30–60 minutes. Shorter work stays unscheduled.")
    }
  }

  private var privacySection: some View {
    Section("Privacy") {
      Text("Saved locally on this device. No account or cloud service is required.")
    }
  }

  private var selectedTimeZone: Binding<String> {
    Binding(
      get: { store.state.timeZoneID },
      set: { zone in
        do { try store.setTimeZone(zone) }
        catch { self.error = error.localizedDescription }
      })
  }
}
