# Temryva technical plan

## Architecture

```mermaid
flowchart TD
  Views[SwiftUI views] --> Store[PlannerStore]
  Views --> Core[StudyPlannerCore]
  Store --> Core
  Store --> Data[SwiftData ModelContext and StoredPlanner]
  Core --> Scheduler[Scheduler, value models and scenario rules]
  Scheduler --> Foundation
```

StudyPlannerApp creates the container with CloudKit disabled. PlannerStore is main-actor isolated and owns the saved snapshot. Today reads the approved schedule, Plan owns the preview and What-if routes, and Workload opens focused editors. Preview and comparison tasks calculate from captured value snapshots away from the main actor. The views publish completed results only while their request is active. Approval and Apply still pass through PlannerStore.

## Stack and constraints

| Technology | Role and maintenance |
|---|---|
| Swift 6 | Typed value models and concurrency checking. Keep the Foundation-only core portable. |
| SwiftUI | Native navigation, forms and transient view state for iOS 17+. Prefer existing controls before custom UI. |
| SwiftData | Local snapshot persistence with explicit save and version handling. Revisit normalized entities only if history or independent queries justify a migration. |
| Foundation | Codable and Gregorian calendar, IANA zones and dates. Test DST and calendar boundaries. |
| SwiftPM | Dependency-free StudyPlannerCore library and isolated core tests. Preserve standalone package execution. |
| XCTest | Core fixtures and app-hosted persistence probes. Apple frameworks require a simulator for hosted tests. |
| XCUITest | UI navigation and PNG capture coordination. Labels and capture timing can drift. |
| Xcode and iOS Simulator | Build shared Temryva scheme for ARM64 iOS Simulator. This environment does not provide native Apple tooling on Windows. |
| GitHub Actions | Standard macos-15 runner. Preserve actual toolchain and runtime logs, bounded execution and artifacts. |
| Appetize | Optional manual browser preview using Temryva.zip. Simulator success does not verify external runtime or physical devices. |

## Scheduling

The caller supplies an explicit planning instant and zone. Scheduler validates input, adds 14 local Gregorian calendar days, expands weekly availability, clips and unions free intervals and subtracts fixed commitments. Weekly commitments repeat from the original local date. Calendars resolve missing DST times forward and use Foundation's default repeated-time occurrence. Session duration uses elapsed minutes.

Tasks order by deadline, higher priority and lexical UUID. Exclude completed tasks, report overdue work as unscheduled, and count later deadlines separately. Compare cumulative minutes due with usable minutes before each deadline as a necessary capacity bound. Place within half-open free intervals and at or before deadlines, using 30–60 minute defaults and rebalancing short tails where possible. Valid bounded capacity failure yields Over Capacity. Incomplete heuristic placement without proof yields Needs Adjustment. Report invalid inputs and completed placement distinctly. This heuristic provides no guarantee of global optimality.

## Persistence and upgrades

Study Log saves each history entry and its workload deduction in the same PlannerStore transaction. The history key is optional in the existing Codable snapshot, so older payloads decode with an empty history and the upgrade fixture retains its original representation until a new session is logged.

A new log records the task ID and saved revision. Undo checks the latest entry ID, current revision, and restored workload bounds before committing the restored task and shortened history. Older entries without this metadata remain readable.

StoredPlanner schema version 1 wraps a Codable PlannerState payload with inputs, revision, time zone and approved plan. Scenario Apply validates baseline revision and persists the new state as one SwiftData write. PlannerStore keeps the previous payload and only publishes updated state on successful save. Expose decode, version and storage failures without resetting. Preserve the app bundle identifier and verify version changes against old fixture stores. In-place simulator upgrade from 0.1.0 to 0.2.0 has equivalent snapshots in run 48966672121. Plan explicit migration and rollback before introducing incompatible schema changes. Sandbox paths can relocate during installation.

Approval checks the captured input, revision, report time zone and selected planning day at the store boundary. The planner uses the same zone-aware day check for stale display. See the [Phase 6 evidence](docs/verification/scheduling-and-persistence-regression.md).

## Performance protocol

The two-second limit for 100 tasks is unmeasured. Use a Release build on an agreed physical iPhone and record model, iOS, toolchain, SHA and power state. Use an explicit start and zone, deterministic IDs, mixed deadlines, commitments and availability. Verify workload and schedule invariants before timing. Measure only generation with a monotonic clock, five warmups and 30 measured iterations. Publish raw values, median, p95 and maximum. Accept when all measured iterations are within two seconds. Report simulator numbers separately if used for development.

## CI and phase sequencing

Use manual iOS Simulator Preview dispatch. Resolve and test the package, compile ARM64, validate metadata and ZIP, boot and launch, run hosted and UI tests, capture screenshots and test populated store upgrade in a separate disposable simulator. Retain four downloadable artifacts, XCTest bundles and before/after snapshots. Confirm Appetize separately by manual execution.

Phase 6 exercises and fixes confirmed functional defects in workload, planner and scenario order. Phase 7 creates approved accessible identity and presentation on stable flows. Phase 8 expands regression, accessibility, device and usability coverage and measures performance. Phase 9 records release evidence, version, limitations and demonstration assets. See tasks.md for the execution backlog.

## Traceability

The [Field Notes design system](docs/archive/field-notes/design-system.md) and its Phase 7.2 results are historical evidence for T7-001 and T7-002. The approved [planner redesign](docs/design/interface-design.md) is tracked under T7-003 with iOS 17 as the deployment minimum. The regression suite retains the end-to-end clipping audit, captures both motion settings, and checks positive and negative What-if changes. See the [Phase 7 report](docs/verification/field-notes-design-and-accessibility.md) for the last recorded native results.

| Principles | Requirement | Component | Task | Existing evidence or verification |
|---|---|---|---|---|
| C04 C06 C08 | FR-WORK-001 | InputEditor / PlannerStore | T6-001 T7-002 T8-001 | Editor screenshots and hosted reload |
| C04 C08 | FR-WORK-002 | InputEditor / Scheduler | T6-001 T7-002 T8-001 | Weekly commitment and capacity tests |
| C03 C04 | FR-PLAN-001 | Scheduler | T6-002 T8-001 | Determinism and DST tests |
| C04 C05 C10 | FR-PLAN-002 | Scheduler / PlannerView / ReportView | T6-002 T7-002 T7-005 T8-001 | Capacity tests and SC-06. Native guided review pending. |
| C06 | FR-PLAN-003 | PlannerView / PlannerStore | T6-002 T8-001 | Core staleness and upgrade approval |
| C06 C08 | FR-SCEN-001 | Scenario / ScenarioView | T6-003 T7-002 T7-005 T8-001 | Core draft isolation and SC-07 |
| C06 C07 | FR-SCEN-002 | Scenario / PlannerStore | T6-003 T8-001 | Core revision guard and hosted Apply |
| C09 C13 | NFR-PERF-001 | Scheduler | T8-002 | Release timing pending |
| C07 C09 | NFR-DATA-001 | PlannerStore / upgrade probe | T6-003 T8-001 | Both upgrade probes and matched snapshots |
| C01 C10 | NFR-A11Y-001 | SwiftUI views and assets | T7-001 T7-002 T8-001 | SC-01 Light and Dark, full audit pending |
| C02 C11 | NFR-PRIV-001 | Local store and SwiftPM | T8-001 T9-001 | Source audit, offline smoke pending |
| C09 C12 C13 C14 | NFR-REL-001 | CI, artifact scripts and documentation | T7-001 T9-001 | Run 48966672121, latest Appetize pending |
