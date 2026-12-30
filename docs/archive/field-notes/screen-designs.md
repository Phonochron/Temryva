# Field Notes native layouts

Open the [interactive Field Notes design study](interface-preview.html) locally in a browser. It shows representative Planner, Edit Inputs and What-if compositions with fictional values. Toggle Dark mode and Reduce motion. Use Replay or Generate to see the proposed movement. Browser interactions simulate state and do not use production data. The native tab bar stays Planner, What-if and Settings. The editor remains a sheet linked from the Planner.

| Screen | Reading and action order |
|---|---|
| First-use Planner | Temryva masthead, first-use guidance, Manage tasks and availability. Count rows remain readable when zero. |
| Saved workload | Course and pending counts, No approved plan state, Generate 14-day preview, Edit inputs as secondary. |
| Preview | Preview and unsaved label, feasibility status, workload/capacity summary, Approve and Discard, sessions and reasons. On invalid input, keep approval unavailable and show the existing validation text. |
| Approved or stale plan | Approved label and date, status and next session. A stale notice names the action to regenerate. Preserve the old saved plan until an explicit approval. |
| Editor | Section summaries and existing disclosure groups for Courses, Tasks, Availability and Commitments. Native controls preserve durations, pickers and delete protection. Save/Cancel stay in the toolbar. Validation feedback appears at the edit boundary. |
| Feasibility | Text and symbol for Fully Scheduled, Over Capacity, Needs Adjustment, Invalid Input or No active tasks. Show the reason first when intervention is needed. Details include period, zone, risk, horizon, all minute counts and explanations. |
| Schedule | Scroll by local date. Group existing sessions chronologically. Each row includes task, course where available, localized start/end and duration. |
| What-if | Draft status, Baseline / Proposed / Difference with units and explicit signs. Report feasibility change and sessions added or removed. Keep Edit, Apply and Discard. An increase in required work uses neutral styling. |
| Settings | Native time zone picker, scheduling rules and privacy. Keep the current zone legible and read controls in order. |

The review prototype illustrates hierarchy, texture and movement. The [native evidence](../../verification/field-notes-design-and-accessibility.md) compares the Field Notes screens with the Phase 6.1 simulator baseline. Metrics read directly from planner reports and scenario drafts.

## Implementation and verification sequence

1. Confirm design and icon selection. Build the adaptive token and status styles, assign the approved icon through the existing AppIcon set, and inspect small-size legibility on the simulator.
2. Introduce the masthead, planner states and chronology in PlannerView and ReportView. Preserve identifiers and the approved preview snapshot boundary. Expose readable minutes and progress metrics to VoiceOver.
3. Tighten the editor summaries and error cues. Restructure scenario metrics with signed values and adaptive stacking while retaining the transaction boundary.
4. Run the 27 baseline tests and probes plus focused accessibility/layout checks. Preserve SC-01 through SC-13, add representative dark and accessibility-size variants, check manifest and four artifacts, and compare native screenshots against Phase 6.
5. Record actual native findings, revise any shell/content/motion conflicts and rerun affected checks. Retain 0.2.0 for review. Any version milestone and publication are separate decisions.
