# Temryva execution backlog

Phase 6 functional tasks were verified through domain, hosted and UI evidence. Later tasks remain proposed. Authorize the phase before implementation. Phase 4.1 is historical and complete for engineering verification, with 16 tests and nine PNGs in run 48966672121.

## T6-001 Audit workload editing

- Phase 6. Status **Verified in Phase 6.1**. See [Phase 6 report](docs/verification/scheduling-and-persistence-regression.md).
- Requirements `FR-WORK-001`, `FR-WORK-002`. Constitution C04, C06, C09.
- Dependencies Phase 4.1.
- Sources App/InputEditor.swift, App/PlannerStore.swift.
- Steps. Exercise course/task CRUD, completion, invalid fields, linked-course deletion, recurring windows, commitments, save and cancel.
- Tests. Hosted input validation and populated editor smoke test.
- Acceptance. Valid edits reopen correctly, invalid and cancelled edits leave saved state intact.
- Evidence. Input fixtures, before/after values and failure messages.

## T6-002 Audit preview and feasibility

- Phase 6. Status **Verified in Phase 6.1**. See [Phase 6 report](docs/verification/scheduling-and-persistence-regression.md).
- Requirements `FR-PLAN-001`, `FR-PLAN-002`, `FR-PLAN-003`. Constitution C03, C04, C05, C06.
- Dependencies T6-001.
- Sources App/PlannerView.swift, App/ReportView.swift, Sources/StudyPlannerCore/Scheduler.swift.
- Steps. Run empty, normal, overload and adjustment fixtures. Compare counts and explanations with free intervals. Approve, discard, change time zone and verify stale indication.
- Tests. Core golden scenarios and populated planner UI checks.
- Acceptance. Status and capacity match fixtures. Approval is explicit and stale plans are flagged.
- Evidence. Fixture table, screenshots and core assertions.

## T6-003 Audit scenarios and failure recovery

- Phase 6. Status **Verified in Phase 6.1**. See [Phase 6 report](docs/verification/scheduling-and-persistence-regression.md).
- Requirements `FR-SCEN-001`, `FR-SCEN-002`, `NFR-DATA-001`. Constitution C06, C07, C09.
- Dependencies T6-002.
- Sources App/ScenarioView.swift, App/PlannerStore.swift, Sources/StudyPlannerCore/Scenario.swift.
- Steps. Exercise comparison, Apply and Discard. Simulate revision mismatch, unsupported schema and save failure on disposable data. Fix confirmed defects within approved scope.
- Tests. Core conflict tests and hosted failure/reopen checks.
- Acceptance. Draft isolation and atomic Apply hold. Failed operations retain previous state and surface errors.
- Evidence. Reproduction, failing/passing evidence and snapshot diffs.

## T7-001 Define native design and final identity

- Phase 7. Status **Closed**. The approved Field Notes identity rendered in Light and Dark Mode, and the approved Monogram was verified in the native ARM64 bundle. See the [Phase 7 report](docs/verification/field-notes-design-and-accessibility.md).
- Requirements `NFR-A11Y-001`, `NFR-REL-001`. Constitution C01, C10, C14.
- Dependencies T6-003.
- Sources App/Assets.xcassets, App/PlannerView.swift.
- Steps. Define accessible color, typography, spacing and component roles. Present icon options for approval and inspect small sizes.
- Tests. Visual review and native icon build.
- Acceptance. Approved identity and styles render consistently in both appearances.
- Evidence. Concept decision, screenshots and bundle metadata.

## T7-002 Refine main flows and presentation

- Phase 7. Status **Open. Native captures verified. Largest-text clipping audit remains unresolved.**
- Requirements `FR-WORK-001`, `FR-WORK-002`, `FR-PLAN-002`, `FR-SCEN-001`, `NFR-A11Y-001`. Constitution C06, C08, C10.
- Dependencies T7-001.
- Sources App/InputEditor.swift, App/ReportView.swift, App/PlannerView.swift, App/ScenarioView.swift.
- Steps. Prototype improved inputs, timeline, capacity visuals, empty states and scenario comparisons. Apply approved patterns and check VoiceOver and largest sizes.
- Tests. Light/Dark UI regression, largest-text audit, focused Planner viewport diagnosis, system Reduce Motion and signed What-if comparisons.
- Acceptance. Existing actions remain reachable and values remain readable without clipping.
- Evidence. Before/after captures and accessibility findings.

## T7-003 Redesign the native planner

- Status **Implemented locally. Native verification pending.** The approved design replaces the Field Notes presentation and supports iOS 17 and later.
- Requirements `FR-WORK-001`, `FR-WORK-002`, `FR-PLAN-003`, `FR-SCEN-001`, `FR-SCEN-002`, `NFR-A11Y-001`, `NFR-PERF-001`.
- Today displays the next session and the workload covered by an approved plan. Plan owns previews and What-if. Workload opens focused editors.
- Test navigation, draft behavior, the largest accessibility text size, both appearances, and Reduce Motion on a simulator. Profile scheduling and animation on a physical device.
- See the [research and interactive concept](docs/design/interface-design.md).

## T7-004 Add Study History

- Status **Implemented locally. Native verification pending.**
- Requirements FR-WORK-001, NFR-DATA-001, NFR-A11Y-001. Constitution C06, C07, C10.
- Check the Today route, empty state, date grouping, and current-week total. Verify a saved entry survives reload and a rejected or failed save changes neither history nor workload.
- Verify Undo from Today and Study History. Cover reload, a stale revision, a duplicate Undo, and a failed write.

## T7-005 Connect deadline review to study time

- Status **Implemented locally. Native verification pending.**
- Requirements FR-PLAN-002, FR-PLAN-003, FR-SCEN-001, FR-SCEN-002, NFR-A11Y-001.
- All 20 StudyPlannerCore tests passed in Swift 6.0 on Linux, including deadline capacity, draft application and decoding a legacy gap without a capacity field.
- Native coverage is pending for the deadline summary before approval, focused availability editing, cancellation, preview of remaining work, and explicit save and approval.
- Check the Today review route and the guided result in Light and Dark Mode, largest Dynamic Type, and Reduce Motion in native CI.

## T8-001 Expand functional and device regression

- Phase 8. Status **Not started**.
- Requirements `FR-WORK-001`, `FR-WORK-002`, `FR-PLAN-001`, `FR-PLAN-002`, `FR-PLAN-003`, `FR-SCEN-001`, `FR-SCEN-002`, `NFR-DATA-001`, `NFR-A11Y-001`, `NFR-PRIV-001`. Constitution C02, C03, C04, C07, C09, C10.
- Dependencies T7-002.
- Sources Tests/StudyPlannerCoreTests/SchedulerTests.swift, AppTests/PersistenceTests.swift, UITests/PlannerFlowUITests.swift, scripts/ios/verify-store-upgrade.sh.
- Steps. Add deterministic generated and DST edge fixtures. Verify saved populated flows, offline smoke, accessibility and upgrade across supported device coverage. Run student sessions if feasible.
- Tests. Package, hosted and UI tests plus device checklist.
- Acceptance. Record tested OS/device matrix, invariant coverage and usability gaps. Separate physical-device and simulator evidence.
- Evidence. Run URLs, result bundles, screenshots and session notes if conducted.

## T8-002 Measure scheduling performance

- Phase 8. Status **Not started**.
- Requirements `NFR-PERF-001`. Constitution C09, C13.
- Dependencies T6-002.
- Sources Sources/StudyPlannerCore/Scheduler.swift, Tests/StudyPlannerCoreTests/SchedulerTests.swift.
- Steps. Run the benchmark in plan.md using a deterministic 100-task fixture and record environment and distributions.
- Tests. Release benchmark with fixture correctness assertions.
- Acceptance. Report whether the two-second target is met on the named reference device.
- Evidence. Fixture, commit, raw timings and device details.

## T9-001 Prepare release and portfolio evidence

- Phase 9. Status **Not started**.
- Requirements `NFR-REL-001`, `NFR-PRIV-001`. Constitution C11, C12, C13, C14.
- Dependencies T8-001 T8-002.
- Sources README.md, CHANGELOG.md, docs/guides/ios-simulator-preview.md, .github/workflows/ios-preview.yml.
- Steps. Confirm version, run release checklist, capture approved screenshots and demo, document limitations and publish only with authorization.
- Tests. Native release-candidate CI and manual Appetize smoke.
- Acceptance. Document reproducible downloads, observed runtime, release decision and known gaps.
- Evidence. Artifact links, SHA, demo, release notes and approval.
