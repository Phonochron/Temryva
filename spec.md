# Temryva product specification

## Product overview and problem

Temryva is an offline iPhone study planner. Students need a way to compare deadlines and remaining academic work with usable study time, understand shortfalls and explore changes before committing to them.

## Target users, needs and objectives

The intended users are students managing multiple courses and deadlines. They need local workload entry, understandable schedules, and reversible exploration. The MVP aims to make capacity visible, preserve user control and retain saved state between launches. These needs are product assumptions pending student validation.

## Scope and journeys

- **MVP-01 Academic Workload Management.** Open Workload to edit courses, tasks, weekly windows, or commitments. Each editor offers Save and Cancel.
- **MVP-02 Adaptive Study Planning.** Open Plan to generate a 14-calendar-day preview, inspect feasibility and sessions, then approve or discard. Today shows the next session and workload coverage for a current approved plan. Change the planning time zone from the Settings toolbar.
- **MVP-03 What-if Scenario Analysis.** Open What-if from Plan, create a draft, edit proposed inputs, compare baseline and proposed metrics, then Apply or Discard.

## Non-goals

Machine learning, generative AI, sync, authentication, social features, subscriptions, mandatory connectivity, backend services and Android are outside the MVP.

## Functional requirements and acceptance

All rows are required. Implementation status describes observed source. Phase 4.1 is the historical baseline. Phase 6.1 combines domain, hosted persistence and UI evidence in the [functional audit](docs/verification/scheduling-and-persistence-regression.md).

| ID | Requirement and acceptance | Implementation and source | Evidence and remaining check |
|---|---|---|---|
| FR-WORK-001 | Add, edit and delete courses and tasks. Keep deadline, estimated and remaining minutes, priority and completion. Reject deletion of a referenced course. Cancel leaves saved input unchanged. | Implemented in InputEditor, Models and PlannerStore. | UI reaches editors, SwiftData reload covers saved inputs. Exercise full CRUD, mark complete, invalid values and cancellation with populated data. |
| FR-WORK-002 | Edit weekly availability and fixed commitments. Validate day/time boundaries, merge overlapping free windows and subtract conflicts. | Implemented in InputEditor, Scheduler and PlannerStore. | Core capacity and weekly commitment tests, UI availability screenshot. Verify commitment entry and boundary errors in UI. |
| FR-PLAN-001 | Generate equivalent 14-local-day previews for identical inputs and context. Respect deadlines, session bounds, capacity and time zone. | Implemented in Scheduler and PlannerView. | Core determinism, duration, DST and boundary cases. Verify populated preview and zone changes through the UI. |
| FR-PLAN-002 | Explain status, remaining workload and unscheduled work. Require an actual capacity shortfall for Over Capacity. Distinguish empty, invalid and adjustment cases. | Implemented in Scheduler and ReportView. Phase 6 displays an explicit message for valid workloads with no pending tasks. | Core status cases and empty report screenshot. Validate populated and overloaded reports and verify the new empty message in native CI. |
| FR-PLAN-003 | Preview leaves saved state intact. Approve only at the captured revision. Discard preserves the prior plan. Flag approved plans after changed inputs, zone or day. | Implemented in PlannerView, Models and PlannerStore. | Core stale detection and seeded approval during upgrade. Test approval, discard and stale state end to end. |
| FR-SCEN-001 | Compare an isolated draft against baseline at the same planning instant. Show capacity, workload and changed-session metrics. Discard preserves saved state. | Implemented in Scenario, ScenarioView and Scheduler. | Core scenario isolation and UI entry screenshot. Verify populated comparison and discard through UI. |
| FR-SCEN-002 | Apply valid proposals at current revision, persist input and plan together, reject conflicts without a write. | Implemented in Scenario and PlannerStore. | Core stale rejection and hosted Apply. Verify conflict and failed save behavior against retained state. |

## Non-functional requirements

| ID | Priority | Requirement and acceptance | Status, component and evidence | Remaining check |
|---|---|---|---|---|
| NFR-PERF-001 | Required target | Generate a 100-task workload within two seconds under the release benchmark in plan.md. | Unmeasured in Scheduler. CI correctness results provide no timing SLA. | Execute and publish the benchmark. |
| NFR-DATA-001 | Required | Persist versioned state, reopen supported data and preserve the store on unsupported versions or save/open failures. | PlannerStore and UpgradeProbe implement snapshot and error paths. CI verified simulator 0.1.0 to 0.2.0 snapshots. | Exercise error recovery and a physical-device upgrade if available. |
| NFR-A11Y-001 | Required | Core flows work with VoiceOver, large text and Light/Dark appearance. Labels remain discoverable and readable. | Native controls and some explicit labels in App. CI covers both planner appearances. | Full appearance, accessibility and Dynamic Type checks. |
| NFR-PRIV-001 | Required | Plan, save and reopen in airplane mode without account setup or network dependency. | Local SwiftData and dependency-free core observed. Settings describes local storage. | Complete offline smoke test. |
| NFR-REL-001 | Required | Build native ARM64 and publish app ZIP, test results, logs and screenshots with a reproducible pipeline. Keep release evidence tied to a SHA. | Workflow and scripts verified with 16 tests and four artifacts. | Release candidate rerun, Appetize confirmation and supported-device checks. |

## Edge cases and limitations

Cover no courses or availability, invalid references, completed or overdue work, exact deadlines, work outside the horizon, short session tails, overlapping windows, overnight recurrence, DST gaps and overlaps, stale revisions, save failure and unsupported schema. Current UI automation demonstrates navigation and screenshots with fictional fixtures. Phase 6 exercised a feasible populated preview, persisted approval and scenario behavior. Full accessibility, physical-device upgrades and device-matrix coverage remain incomplete. The latest Appetize build awaits runtime confirmation.

## Presentation review

The approved [planner redesign](docs/design/interface-design.md) uses native system navigation and colors on iOS 17 and later. The implementation preserves approval, discard, session placement, and persistence semantics. NFR-A11Y-001 requires clipping and element-description checks at the largest accessibility text size, with explicit status labels and system Reduce Motion. FR-SCEN-001 requires signed differences with their original units and neutral treatment when a larger value is not inherently beneficial. The [Phase 7 report](docs/verification/field-notes-design-and-accessibility.md) records prior Field Notes evidence.

## Open questions

Which physical iPhone should anchor performance and release coverage? Can students participate in usability sessions? What empty-state guidance improves comprehension? Verify these before treating preferences or performance as measured.
