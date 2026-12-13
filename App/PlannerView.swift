import StudyPlannerCore
import SwiftUI

struct PlannerView: View {
  @Bindable var store: PlannerStore
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(\.dynamicTypeSize) private var typeSize
  @State private var editing = false
  @State private var preview: SchedulerReport?
  @State private var previewInput: PlannerInput?
  @State private var previewRevision: Int?
  @State private var error: String?

  var body: some View {
    TabView {
      NavigationStack {
        List {
          FieldNotesMasthead(
            eyebrow: "14-DAY PLANNER", title: "Field Notes", detail: plannerSummary)
            .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
          Section("Your workload") {
            LabeledContent("Courses", value: "\(store.state.input.courses.count)")
            LabeledContent(
              "Pending tasks", value: "\(store.state.input.tasks.filter { !$0.isComplete }.count)")
            if store.state.input.courses.isEmpty && preview == nil {
              manageButton.buttonStyle(FieldNotesPrimaryAction())
            } else {
              manageButton
            }
          }
          .monospacedDigit()
          .listRowBackground(FieldNotes.surface)
          Section("Generate a plan") {
            if preview == nil && !store.state.input.courses.isEmpty {
              generateButton.buttonStyle(FieldNotesPrimaryAction())
            } else {
              generateButton
            }
            Text(
              "Your approved schedule changes only when you approve a preview."
            )
            .font(.caption)
            .fixedSize(horizontal: false, vertical: true)
          }
          .listRowBackground(FieldNotes.surface)
          if let preview, let previewInput, let previewRevision {
            Section("Preview actions") {
              Button("Approve this plan") {
                do {
                  try store.approve(preview, input: previewInput, revision: previewRevision)
                  self.preview = nil
                } catch { self.error = error.localizedDescription }
              }
              .buttonStyle(FieldNotesPrimaryAction())
              .disabled(preview.status == .invalidInput)
              Button("Discard preview", role: .cancel) {
                withAnimation(reduceMotion ? nil : FieldNotes.transition) { self.preview = nil }
              }
            }
            .listRowBackground(FieldNotes.surface)
            ReportView(report: preview, input: previewInput, stateLabel: "Preview · Unsaved")
              .transition(.opacity)
          } else if let plan = store.state.approvedPlan {
            if plan.isStale(input: store.state.input, timeZoneID: store.state.timeZoneID)
              || !plan.report.context.isOnPlanningDay(.now)
            {
              Section {
                FieldNotesStatus(
                  title: "This schedule is outdated. Generate a new preview.",
                  symbol: "clock.badge.exclamationmark", color: FieldNotes.warning)
              }
              .listRowBackground(FieldNotes.surface)
            }
            ReportView(report: plan.report, input: plan.input, stateLabel: "Approved plan")
          } else {
            Section {
              Text("Add courses, tasks and weekly study windows, then generate your first plan.")
                .foregroundStyle(FieldNotes.secondary)
            }
            .listRowBackground(FieldNotes.surface)
          }
        }
        .fieldNotesList()
        .navigationTitle("Temryva")
        .navigationBarTitleDisplayMode(.inline)
      }.tabItem { Label("Planner", systemImage: "calendar") }
      ScenarioView(store: store).tabItem { Label("What-if", systemImage: "arrow.triangle.branch") }
      NavigationStack {
        Form {
          Section("Planning time zone") {
            Picker(
              "Time zone",
              selection: Binding(
                get: { store.state.timeZoneID },
                set: { zone in
                  do { try store.setTimeZone(zone) } catch {
                    self.error = error.localizedDescription
                  }
                })
            ) {
              ForEach(TimeZone.knownTimeZoneIdentifiers, id: \.self) { Text($0).tag($0) }
            }
          }
          .listRowBackground(FieldNotes.surface)
          Section("Scheduling rules") {
            Text(
              "14-day horizon · earliest deadline first · priority breaks deadline ties · sessions of 30–60 minutes."
            )
            Text(
              "Work shorter than 30 minutes remains unscheduled. This heuristic does not guarantee an optimal plan."
            )
          }
          .listRowBackground(FieldNotes.surface)
          Section("Privacy") {
            Text("Saved locally on this device. No account or cloud service is required.")
          }
          .listRowBackground(FieldNotes.surface)
        }
        .fieldNotesList()
        .navigationTitle("Settings")
      }.tabItem { Label("Settings", systemImage: "gearshape") }
    }
    .tint(FieldNotes.primary)
    .environment(\.timeZone, TimeZone(identifier: store.state.timeZoneID) ?? .current)
    .onChange(of: store.state.revision) {
      preview = nil
    }
    .sheet(isPresented: $editing) {
      InputEditor(input: store.state.input) { try store.save(input: $0) }
    }
    .alert(
      "Unable to update planner",
      isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })
    ) {
      Button("OK") { error = nil }
    } message: {
      Text(error ?? "")
    }
  }

  private var manageButton: some View {
    Button {
      editing = true
    } label: {
      if typeSize.isAccessibilitySize {
        Text("Manage tasks and availability")
          .fixedSize(horizontal: false, vertical: true)
          .multilineTextAlignment(.leading)
      } else {
        Label("Manage tasks and availability", systemImage: "square.and.pencil")
      }
    }
  }

  private var generateButton: some View {
    Button {
      let input = store.state.input
      let report = Scheduler.generate(input, context: store.planningContext())
      previewInput = input
      previewRevision = store.state.revision
      withAnimation(reduceMotion ? nil : FieldNotes.transition) { preview = report }
    } label: {
      if typeSize.isAccessibilitySize {
        Text("Generate 14-day preview")
          .fixedSize(horizontal: false, vertical: true)
          .multilineTextAlignment(.leading)
      } else {
        Label("Generate 14-day preview", systemImage: "calendar.badge.plus")
          .fixedSize(horizontal: false, vertical: true)
      }
    }
  }

  private var plannerSummary: String {
    if preview != nil { return "Preview ready to review." }
    if let approved = store.state.approvedPlan {
      if approved.isStale(input: store.state.input, timeZoneID: store.state.timeZoneID)
        || !approved.report.context.isOnPlanningDay(.now) {
        return "Refresh the approved plan."
      }
      if let next = approved.report.sessions.first(where: { $0.end > .now }),
         let task = approved.input.tasks.first(where: { $0.id == next.taskID }) {
        return "Next session: \(task.title)"
      }
      return "Your approved plan is saved."
    }
    return store.state.input.courses.isEmpty
      ? "Add a course to start planning." : "No approved plan yet."
  }
}
