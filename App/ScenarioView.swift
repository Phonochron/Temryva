import StudyPlannerCore
import SwiftUI

struct ScenarioView: View {
  @Bindable var store: PlannerStore
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(\.dynamicTypeSize) private var typeSize
  @State private var draft: ScenarioDraft?
  @State private var editing = false
  @State private var error: String?

  var body: some View {
    NavigationStack {
      List {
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
              "Baseline: \(draft.baseline.status.rawValue) → Proposed: \(proposed.status.rawValue)"
            ).font(.subheadline.weight(.semibold))
          }
          .listRowBackground(FieldNotes.surface)
          Section("Draft actions") {
            Button("Edit scenario") { editing = true }
            Button("Apply scenario") {
              do {
                try store.apply(draft)
                self.draft = nil
              } catch { self.error = error.localizedDescription }
            }
            .buttonStyle(FieldNotesPrimaryAction())
            .disabled(
              proposed.status == .invalidInput || draft.baselineRevision != store.state.revision)
            Button("Discard scenario", role: .cancel) {
              withAnimation(reduceMotion ? nil : FieldNotes.transition) { self.draft = nil }
            }
            if draft.baselineRevision != store.state.revision {
              FieldNotesStatus(title: "Baseline changed. Discard and start a new scenario.",
                               symbol: "exclamationmark.circle", color: FieldNotes.warning)
            }
          }
          .listRowBackground(FieldNotes.surface)
          ReportView(report: proposed, input: draft.input)
        } else {
          Section {
            FieldNotesMasthead(eyebrow: "A DRAFT WORKSPACE", title: "Try a different week",
                               detail: "Compare changes before applying them to your plan.")
              .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
              .listRowBackground(Color.clear)
            Button("Create scenario", systemImage: "plus") {
              let next = ScenarioDraft(state: store.state, context: store.planningContext())
              withAnimation(reduceMotion ? nil : FieldNotes.transition) { draft = next }
            }
            .buttonStyle(FieldNotesPrimaryAction())
            .listRowBackground(FieldNotes.surface)
          }
        }
      }
        .fieldNotesList()
        .navigationTitle("What-if")
        .sheet(isPresented: $editing) {
          if let draft {
            InputEditor(input: draft.input) { input in
              let errors = Scheduler.validate(input, context: draft.context)
              guard errors.isEmpty else {
                throw StoreError.validation(errors.joined(separator: "\n"))
              }
              self.draft?.input = input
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
      .animation(reduceMotion ? nil : FieldNotes.transition, value: proposed)
    }
    .padding(.vertical, 4)
  }

  private func metricValue(_ label: String, _ value: String) -> some View {
    VStack(alignment: .leading, spacing: 2) {
      Text(label).font(.caption).foregroundStyle(FieldNotes.secondary)
      Text(value).font(.subheadline.weight(.medium)).foregroundStyle(FieldNotes.ink)
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(label)
    .accessibilityValue(value)
  }
}
