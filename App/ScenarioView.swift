import StudyPlannerCore
import SwiftUI

struct ScenarioView: View {
  private struct ComparisonRequest: Sendable {
    let id = UUID()
    let calculate: @Sendable () -> ScenarioDraft
  }

  let store: PlannerStore
  var availabilityContext: PlanningContext? = nil
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(\.dynamicTypeSize) private var typeSize
  @State private var draft: ScenarioDraft?
  @State private var editing = false
  @State private var error: String?
  @State private var request: ComparisonRequest?
  @State private var openAvailability = false
  @State private var startedGuidedDraft = false

  var body: some View {
    List {
      if request != nil {
        Section { ProgressView("Calculating comparison") }
      }
      if let draft {
        let proposed = draft.proposed
        Section("Compare at the same planning start") {
          metric("Available minutes", draft.baseline.availableMinutes, proposed.availableMinutes, unit: "min")
          metric("Required minutes", draft.baseline.requiredMinutes, proposed.requiredMinutes, unit: "min")
          metric("Scheduled minutes", draft.baseline.scheduledMinutes, proposed.scheduledMinutes, unit: "min")
          metric(
            "Unscheduled minutes", draft.baseline.unscheduledMinutes, proposed.unscheduledMinutes, unit: "min")
          metric(
            "Fully scheduled tasks", draft.baseline.fullyScheduledTasks,
            proposed.fullyScheduledTasks)
          metric("Tasks at risk", draft.baseline.atRiskTasks, proposed.atRiskTasks)
          LabeledContent("Sessions added or removed", value: "\(draft.changedSessions)")
          Text(
            "Baseline: \(draft.baseline.status.rawValue) · Proposed: \(proposed.status.rawValue)"
          ).font(.subheadline.weight(.semibold))
        }
        Section("Draft actions") {
          Button("Edit scenario") { editing = true }
            .disabled(request != nil)
          Button("Apply scenario") {
            do {
              try store.apply(draft)
              self.draft = nil
            } catch { self.error = error.localizedDescription }
          }
          .disabled(
            request != nil || proposed.status == .invalidInput || draft.baselineRevision != store.state.revision)
          Button("Discard scenario", role: .cancel) {
            request = nil
            self.draft = nil
            openAvailability = false
          }
          if draft.baselineRevision != store.state.revision {
            PlannerStatus(title: "Baseline changed. Discard and start a new scenario.",
                          symbol: "exclamationmark.circle")
          }
        }
        ReportView(report: proposed, input: draft.input)
      } else {
        Section {
          Text("Try a different week")
            .font(.system(.title, design: .serif))
            .accessibilityAddTraits(.isHeader)
          Text("Compare changes before applying them to your plan.")
            .foregroundStyle(.secondary)
          Button("Create scenario", systemImage: "plus") {
            createDraft(context: store.planningContext())
          }
          .disabled(request != nil)
        }
      }
    }
      .modifier(PlannerSurface())
      .navigationTitle("Plan Lab")
      .onAppear {
        guard let availabilityContext, !startedGuidedDraft else { return }
        startedGuidedDraft = true
        openAvailability = true
        let current = store.planningContext()
        let matchesDay = availabilityContext.timeZoneID == current.timeZoneID
          && availabilityContext.isOnPlanningDay(current.start)
        createDraft(context: matchesDay ? availabilityContext : current)
      }
      .task(id: request?.id) {
        guard let work = request else { return }
        let calculation = Task.detached(priority: .userInitiated) { work.calculate() }
        let result = await calculation.value
        guard !Task.isCancelled, request?.id == work.id else { return }
        draft = result
        request = nil
        if openAvailability { editing = true }
      }
      .sheet(isPresented: $editing) {
        if let draft {
          InputEditor(input: draft.input, section: openAvailability ? .availability : .all) { input in
            let errors = Scheduler.validate(input, context: draft.context)
            guard errors.isEmpty else {
              throw StoreError.validation(errors.joined(separator: "\n"))
            }
            request = ComparisonRequest { draft.evaluating(input) }
          }
        }
      }
      .onChange(of: editing) {
        if !editing { openAvailability = false }
      }
      .alert(
        "Unable to apply",
        isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })
      ) {
        Button("OK") { error = nil }
      } message: {
        Text(error ?? "")
      }
  }

  private func createDraft(context: PlanningContext) {
    let baseline = store.state
    request = ComparisonRequest { ScenarioDraft(state: baseline, context: context) }
  }

  private func metric(_ title: String, _ baseline: Int, _ proposed: Int, unit: String = "") -> some View {
    let delta = proposed - baseline
    let signed = delta > 0 ? "+\(delta)" : "\(delta)"
    let layout = typeSize.isAccessibilitySize
      ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
      : AnyLayout(HStackLayout(alignment: .top, spacing: 12))
    let suffix = unit.isEmpty ? "" : " " + unit
    return VStack(alignment: .leading, spacing: 8) {
      Text(title).font(.subheadline.weight(.semibold))
      layout {
        metricValue("Baseline", "\(baseline)" + suffix)
          .accessibilityIdentifier("scenario-\(title)-baseline")
        metricValue("Proposed", "\(proposed)" + suffix)
          .accessibilityIdentifier("scenario-\(title)-proposed")
        metricValue("Change", signed + suffix)
          .accessibilityIdentifier("scenario-\(title)-change")
      }
      .monospacedDigit()
      .contentTransition(reduceMotion ? .identity : .numericText())
      .animation(reduceMotion ? nil : PlannerAppearance.feedback, value: proposed)
    }
    .padding(.vertical, 4)
  }

  private func metricValue(_ label: String, _ value: String) -> some View {
    VStack(alignment: .leading, spacing: 2) {
      Text(label).font(.caption).foregroundStyle(.secondary)
      Text(value).font(.subheadline.weight(.medium))
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(label)
    .accessibilityValue(value)
  }
}
