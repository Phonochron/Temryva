import StudyPlannerCore
import SwiftUI

struct ScenarioView: View {
  private struct ComparisonRequest: Sendable {
    let id = UUID()
    let calculate: @Sendable () -> ScenarioDraft
  }

  let store: PlannerStore
  var deadlineGuidance: DeadlineGuidance? = nil
  @Environment(\.dismiss) private var dismiss
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(\.dynamicTypeSize) private var typeSize
  @State private var draft: ScenarioDraft?
  @State private var editing = false
  @State private var error: String?
  @State private var request: ComparisonRequest?
  @State private var openedGuidedEditor = false
  @State private var comparedAvailability = false

  var body: some View {
    List {
      if request != nil, deadlineGuidance == nil || draft == nil {
        Section {
          ProgressView(deadlineGuidance == nil ? "Calculating comparison" : "Checking what fits")
        }
      }
      if let draft {
        let proposed = draft.proposed
        if let deadlineGuidance {
          guidedResult(draft, guidance: deadlineGuidance)
        } else {
          comparison(draft)
          Section("Draft actions") {
            Button("Edit scenario") { editing = true }
              .disabled(request != nil)
            Button("Apply scenario") { apply(draft) }
              .disabled(
                request != nil || proposed.status == .invalidInput || draft.baselineRevision != store.state.revision)
            Button("Discard scenario", role: .cancel) {
              request = nil
              self.draft = nil
            }
            if draft.baselineRevision != store.state.revision {
              PlannerStatus(title: "Baseline changed. Discard and start a new scenario.",
                            symbol: "exclamationmark.circle")
            }
          }
        }
        if deadlineGuidance == nil || comparedAvailability {
          ReportView(report: proposed, input: draft.input,
                     stateLabel: deadlineGuidance == nil ? "Scenario preview" : "Study time preview · Unsaved")
        }
      } else if deadlineGuidance == nil {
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
      .navigationTitle(deadlineGuidance == nil ? "Plan Lab" : "Study Time")
      .task {
        guard let deadlineGuidance, draft == nil, request == nil else { return }
        createDraft(context: deadlineGuidance.context)
      }
      .task(id: request?.id) {
        guard let work = request else { return }
        let calculation = Task.detached(priority: .userInitiated) { work.calculate() }
        let result = await calculation.value
        guard !Task.isCancelled, request?.id == work.id else { return }
        draft = result
        request = nil
        if deadlineGuidance != nil {
          if openedGuidedEditor {
            comparedAvailability = true
          } else {
            openedGuidedEditor = true
            editing = true
          }
        }
      }
      .sheet(isPresented: $editing) {
        if let draft {
          InputEditor(input: draft.input, section: deadlineGuidance == nil ? .all : .availability,
                      deadlineGuidance: deadlineGuidance) { input in
            let errors = Scheduler.validate(input, context: draft.context)
            guard errors.isEmpty else {
              throw StoreError.validation(errors.joined(separator: "\n"))
            }
            request = ComparisonRequest { draft.evaluating(input) }
          }
        }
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

  private func apply(_ draft: ScenarioDraft) {
    do {
      if let deadlineGuidance {
        let now = Date.now
        guard draft.context.isOnPlanningDay(now), deadlineGuidance.gap.deadline > now else {
          throw StoreError.validation("This deadline review is out of date. Return to Plan and generate a new preview.")
        }
      }
      try store.apply(draft)
      if deadlineGuidance != nil { dismiss() }
      else { self.draft = nil }
    } catch { self.error = error.localizedDescription }
  }

  private func guidedResult(_ draft: ScenarioDraft, guidance: DeadlineGuidance) -> some View {
    let proposed = draft.proposed
    let changed = draft.input != store.state.input
    let stale = draft.baselineRevision != store.state.revision
    let remaining = guidance.minutesStillUnscheduled(in: proposed)
    return Section {
      if comparedAvailability {
        VStack(alignment: .leading, spacing: 8) {
          Label("Study time preview", systemImage: "calendar.badge.clock")
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(PlannerAppearance.accent)
          Text(remaining == 0 ? "Study time found" : "\(remaining) min still to schedule")
            .font(.system(.title2, design: .serif))
            .accessibilityAddTraits(.isHeader)
            .contentTransition(reduceMotion ? .identity : .numericText())
            .animation(reduceMotion ? nil : PlannerAppearance.feedback, value: remaining)
          Text("For work due by \(guidance.deadlineLabel)")
            .foregroundStyle(.secondary)
          Text("Scheduled across 14 days: \(draft.baseline.scheduledMinutes) → \(proposed.scheduledMinutes) min")
            .monospacedDigit()
            .accessibilityLabel("Scheduled across 14 days. Before: \(draft.baseline.scheduledMinutes) minutes. After: \(proposed.scheduledMinutes) minutes.")
          if remaining == 0, proposed.unscheduledMinutes > 0 {
            Text("\(proposed.unscheduledMinutes) min of other work still needs study time.")
              .foregroundStyle(.secondary)
          } else if remaining > 0 {
            Text("Try another window before \(guidance.firstTaskDeadlineLabel).")
              .foregroundStyle(.secondary)
          }
        }
        .font(.subheadline)
        .fixedSize(horizontal: false, vertical: true)
        .padding(.vertical, 8)
      } else if request == nil {
        DeadlineGapSummary(guidance: guidance, compact: true)
      }
      if request != nil {
        ProgressView("Checking what fits")
          .padding(.vertical, 8)
      }
      if comparedAvailability, changed, remaining == 0 {
        Button {
          apply(draft)
        } label: {
          Text(proposed.unscheduledMinutes == 0 ? "Save study time and approve plan" :
                "Save study time and approve partial plan")
            .modifier(PlannerActionLabel())
        }
        .buttonStyle(.borderedProminent)
        .tint(PlannerAppearance.accent)
        .disabled(request != nil || stale || proposed.status == .invalidInput)
      }
      Button(comparedAvailability ? "Adjust study time" : "Add study time", systemImage: "clock.badge.plus") {
        editing = true
      }
      .disabled(request != nil || stale)
      .tint(PlannerAppearance.accent)
      if comparedAvailability, changed, remaining > 0 {
        Button("Save study time and approve partial plan") { apply(draft) }
          .disabled(request != nil || stale || proposed.status == .invalidInput)
      }
      if stale {
        Text("Your workload changed. Return to Plan to refresh the preview.")
          .font(.subheadline)
          .foregroundStyle(.secondary)
      }
      if comparedAvailability, !changed, request == nil {
        Text("Weekly study time is unchanged.")
          .font(.footnote)
          .foregroundStyle(.secondary)
      }
    }
    .listRowBackground(PlannerAppearance.sessionSurface)
  }

  private func comparison(_ draft: ScenarioDraft) -> some View {
    let proposed = draft.proposed
    return Section("Compare at the same planning start") {
      metric("Available minutes", draft.baseline.availableMinutes, proposed.availableMinutes, unit: "min")
      metric("Required minutes", draft.baseline.requiredMinutes, proposed.requiredMinutes, unit: "min")
      metric("Scheduled minutes", draft.baseline.scheduledMinutes, proposed.scheduledMinutes, unit: "min")
      metric("Unscheduled minutes", draft.baseline.unscheduledMinutes, proposed.unscheduledMinutes, unit: "min")
      metric("Fully scheduled tasks", draft.baseline.fullyScheduledTasks, proposed.fullyScheduledTasks)
      metric("Tasks at risk", draft.baseline.atRiskTasks, proposed.atRiskTasks)
      LabeledContent("Sessions added or removed", value: "\(draft.changedSessions)")
      Text("Baseline: \(draft.baseline.status.rawValue) · Proposed: \(proposed.status.rawValue)")
        .font(.subheadline.weight(.semibold))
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
