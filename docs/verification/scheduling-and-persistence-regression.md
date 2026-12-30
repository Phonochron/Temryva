# Phase 6 functional audit

**PASS for Phase 6 engineering.** Native verification passed for the approved 0.2.0 scope. Phase 4.1 run [48966672121](https://github.com/Phonochron/Temryva/actions/runs/48966672121) remains the previous baseline of 11 package tests, two SwiftData tests, one UI test and two upgrade probes with eight screens and nine PNGs.

## Audit boundary and task status

SwiftUI owns Planner, Input Editor, Feasibility Report and What-if presentation. PlannerStore owns saved state, SwiftData persistence and approval transaction checks. StudyPlannerCore owns value models, scheduling, input validation and scenario transitions.

| Task | Requirements | Verified evidence |
|---|---|---|
| T6-001 | FR-WORK-001, FR-WORK-002 | Populated UI created, edited and deleted courses and tasks. It rejected deletion of a referenced course, checked Save and Cancel, marked a task complete, edited the remaining duration, selected a study weekday and verified saved deletion after relaunch. Hosted tests checked invalid saves and exact reopened snapshots for availability and commitment creation, edits and removals. Core tests cover invalid weekdays, times and recurring overnight commitments. |
| T6-002 | FR-PLAN-001, FR-PLAN-002, FR-PLAN-003 | Domain fixtures cover deterministic scheduling, deadline and capacity boundaries, all four statuses and the selected-zone day boundary. Hosted tests verified rejection of stale and mismatched previews. UI captured empty, overloaded, approved and feasible reports and checked approval, replacement discard and relaunch. |
| T6-003 | FR-SCEN-001, FR-SCEN-002, NFR-DATA-001 | Domain tests verify comparison context, moved-session count and revision checks. UI exercised comparison, Discard and Apply. Hosted tests verified whole-snapshot reload after discard, valid and invalid Apply, revision conflicts, read-only save failure and intact unsupported or corrupted records. Both upgrade probes passed. |

## Defect register

| ID | Severity and requirement | Reproduction and root cause | Correction and regression |
|---|---|---|---|
| D6-001 | High, FR-PLAN-003 | Generate a report, change persisted input, then invoke the store approval boundary with the original report. The original method only rejected Invalid Input and paired the old report with current inputs. | PlannerStore requires the captured revision and rejects a mismatched report zone or planning day. PlannerView passes the captured revision. The hosted test changes workload and time zone and checks the prior approved plan survives. |
| D6-002 | Medium, FR-PLAN-003 | Compare instants across UTC midnight with a planner in Los Angeles. Both instants share the planning day there. The original view used device midnight and could show the wrong stale badge. | PlanningContext checks the selected Gregorian planning day. The view and store use the same check. A core fixture asserts different UTC and Los Angeles results. |
| D6-003 | Medium, FR-PLAN-002 | Generate with no pending tasks. Previous SC-06 shows Fully Scheduled despite having no work. | ReportView shows No tasks to schedule for empty or completed-only valid workloads while retaining the domain status and counts. The existing UI flow asserts the new text. |

D6-001 now also checks equality with the captured input snapshot. The hosted suite exercised current approval and rejection for input, revision, planning day and zone mismatches, preserving the approved plan. D6-002 passed the selected-zone boundary fixture. D6-003 is visible in the empty report captures. An outdated preview was also visible after workloads changed in the initial run. PlannerView now clears it when the saved revision changes. No data loss was established.

## Phase 6.1 run history

- [48981011291](https://github.com/Phonochron/Temryva/actions/runs/48981011291) passed 25 tests and probes, built and launched natively, and delivered 11 PNGs. Downloaded snapshots matched across the 0.1.0 to 0.2.0 upgrade.
- [48981957773](https://github.com/Phonochron/Temryva/actions/runs/48981957773) and [48982552244](https://github.com/Phonochron/Temryva/actions/runs/48982552244) passed 17 core and seven hosted tests. UI capture failed because the report label did not support the cell hit test. Diagnostic artifacts were preserved.
- [48983029944](https://github.com/Phonochron/Temryva/actions/runs/48983029944) captured both overload and approved report evidence after switching to a viewport check. It then failed to locate a numeric field by the edited task title. The test now saves and reopens the renamed task before locating the field by a stable identifier.
- The hosted read-only test forced an actual SwiftData save error without fault hooks. It checked the same state in memory and in a reopened disk store. The hosted availability and commitment test produced a feasible plan, then verified that saved edits and removals preserved the prior approved snapshot.
- [48984597783](https://github.com/Phonochron/Temryva/actions/runs/48984597783) and [48988942409](https://github.com/Phonochron/Temryva/actions/runs/48988942409) reproduced numeric-field focus and selection failures. The latter passed both upgrade probes even after the UI failure.
- [48991468740](https://github.com/Phonochron/Temryva/actions/runs/48991468740) entered and saved the correct duration and validated all 14 PNGs. Inspection confirmed the feasible preview and 30 required minutes. XCTest failed when it tried to read the Scheduled value below the visible viewport. The next run scrolls the status and exact scheduled value into view before capture. Both upgrade probes passed in this run.
- [49088727355](https://github.com/Phonochron/Temryva/actions/runs/49088727355) still could not address the Scheduled value through the grouped SwiftUI row. The app now exposes a named accessibility value while retaining the displayed label and units.
- [49091283432](https://github.com/Phonochron/Temryva/actions/runs/49091283432) passed the expanded UI test. The Scheduled value was checked as 0 min for an empty report and 30 min in the populated feasible preview. The final rerun adds whole-snapshot equality after scenario discard.

## Fixture coverage

Existing assertions are retained. The listed core fixtures passed in native CI.

| Fixtures | Coverage |
|---|---|
| F01, F06, F16 | Completed-only and empty workload semantics, stable UUID ordering after reversing inputs |
| F02, F03, F17, F19 | Existing normal and deadline cases plus multiple courses, adjacent windows, blocked time and a Jakarta context that changes feasibility |
| F04, F05, F07, F08, F09, F10 | Existing overload, no availability, overdue, outside horizon, overlapping availability and commitment tests |
| F11–F15 | Fragmented capacity without proof, configured session bounds and tails, short work, and priority ordering |
| F18, F20 | Existing DST and invalid cases plus new invalid weekday, minutes and recurring overnight inputs |

The generated workload test checks order, session bounds and minute accounting. The new multi-course fixture checks commitment exclusion and deadlines. This remains finite coverage, not evidence of optimality.

## Skills applied

- spec-driven-development mapped the changes to T6-001 through T6-003 and preserved the Phase 7 gate.
- swift-engineering kept planning-day logic in a Foundation value type and kept writes main-actor isolated.
- swiftui-engineering retained transient previews and corrected empty-report copy within the existing view.
- swiftdata-persistence kept schema and bundle identity stable, tested disposable records and retained upgrade evidence.
- scheduling-correctness distinguished fragmented placement from capacity proof and reused existing interval fixtures.
- ios-testing added targeted domain, hosted and UI assertions without removing baseline checks.
- ios-cloud-preview retained the four artifact categories and original screenshot targets. The manifest adds five populated targets. CI artifacts were inspected against the tested SHA.

## Verification, gates and version

[Run 49093111559](https://github.com/Phonochron/Temryva/actions/runs/49093111559) passed on commit `600f9ad44633cdc793c4193f25d3fe4151c25b09`. GitHub built, installed and launched the ARM64 preview on iPhone 16 Pro with iOS 18.6. The package ZIP retained the same bundle identifier and 0.2.0 version.

| Suite | Executed | Passed | Failed | Skipped |
|---|---:|---:|---:|---:|
| Swift package | 17 | 17 | 0 | 0 |
| Hosted SwiftData | 7 | 7 | 0 | 0 |
| XCUITest | 1 | 1 | 0 | 0 |
| Upgrade probes | 2 | 2 | 0 | 0 |
| Total | 27 | 27 | 0 | 0 |

Windows SwiftPM failed before test selection. The executed results above are from GitHub-hosted macOS CI. The download contains four XCTest result bundles and byte-identical upgrade snapshots with SHA-256 `526acd96579c71165c5cee408aabc8104d82b74ae236bfca36151ca91734e2f4`. All four artifacts were downloaded. The simulator ZIP passed CRC and ARM64 Mach-O checks, and visual inspection matched the screenshot manifest. The screenshot manifest contains 13 targets and 14 PNGs at 1206 x 2622. SC-09 shows saved workload, SC-10 shows the What-if comparison, SC-11 and SC-12 show overload before and after approval, and SC-13 shows the feasible 30-minute schedule. The original eight targets and both planner appearances are preserved.

| Artifact | GitHub archive bytes |
|---|---:|
| [Temryva-iOS-Simulator](https://github.com/Phonochron/Temryva/actions/runs/49093111559/artifacts/16667805596) | 348,540 |
| [ios-preview-screenshots](https://github.com/Phonochron/Temryva/actions/runs/49093111559/artifacts/16667829001) | 3,549,378 |
| [ios-test-results](https://github.com/Phonochron/Temryva/actions/runs/49093111559/artifacts/16667908507) | 3,112,634 |
| [ios-preview-logs](https://github.com/Phonochron/Temryva/actions/runs/49093111559/artifacts/16667913657) | 3,155,279 |

G01 through G03 use the populated editor test, domain validation and hosted snapshot checks. G04 through G08 use scheduling fixtures, report captures and approval checks. G09 through G12 use scenario comparison, store read-only failure, full snapshot reload and upgrade tests. G13 through G16 are supported by the run and downloaded artifacts. G17 is reflected in the updated SDD files. No unresolved Critical or High findings remain within the verified scope for G18.

Coverage combines domain, hosted and UI verification. It does not include every editor control, VoiceOver, the full device matrix or real-user stores. Appetize and physical-device execution remain separate. Keep the engineering preview at 0.2.0 to retain the demonstrated upgrade path. A future 0.3.0 milestone needs a versioned build and relevant upgrade evidence. Phase 7 can begin only after separate authorization.
