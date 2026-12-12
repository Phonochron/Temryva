# Phase 6 functional audit

**PARTIAL PASS.** Targeted corrections and regression coverage are prepared. This revision has no native execution evidence. Phase 4.1 run [48966672121](https://github.com/Phonochron/Temryva/actions/runs/48966672121) remains the previous baseline of 11 package tests, two SwiftData tests, one UI test and two upgrade probes with eight screens and nine PNGs.

## Audit boundary and task status

SwiftUI owns Planner, Input Editor, Feasibility Report and What-if presentation. PlannerStore owns saved state, SwiftData persistence and approval transaction checks. StudyPlannerCore owns value models, scheduling, input validation and scenario transitions.

| Task | Requirements | Evidence prepared | Open verification |
|---|---|---|---|
| T6-001 | FR-WORK-001, FR-WORK-002 | Hosted course/task save, edit and removal, invalid-name and referenced-course rejection, published-state comparison. Core weekday, window and overnight commitment cases. UI saves fictional inputs after capturing the original draft-cancel path. | Native run, complete editor CRUD including commitment edit/remove, invalid numeric fields and populated cancellation comparison. |
| T6-002 | FR-PLAN-001, FR-PLAN-002, FR-PLAN-003 | Core regression fixtures, selected-zone day test, hosted stale approval and previous-plan retention. UI checks empty report, overload, approval, replacement discard and relaunch. | Native run, populated feasible schedule capture and full local-day rollover interaction. |
| T6-003 | FR-SCEN-001, FR-SCEN-002, NFR-DATA-001 | Core moved-session count and context comparison, hosted stale and invalid Apply and corrupt/schema checks, UI draft discard and completion Apply. Retained both upgrade probes. | Native run, full discard snapshot comparison and controlled I/O save-failure recovery. |

## Defect register

| ID | Severity and requirement | Reproduction and root cause | Correction and regression |
|---|---|---|---|
| D6-001 | High, FR-PLAN-003 | Generate a report, change persisted input, then invoke the store approval boundary with the original report. The original method only rejected Invalid Input and paired the old report with current inputs. | PlannerStore requires the captured revision and rejects a mismatched report zone or planning day. PlannerView passes the captured revision. The hosted test changes workload and time zone and checks the prior approved plan survives. |
| D6-002 | Medium, FR-PLAN-003 | Compare instants across UTC midnight with a planner in Los Angeles. Both instants share the planning day there. The original view used device midnight and could show the wrong stale badge. | PlanningContext checks the selected Gregorian planning day. The view and store use the same check. A core fixture asserts different UTC and Los Angeles results. |
| D6-003 | Medium, FR-PLAN-002 | Generate with no pending tasks. Previous SC-06 shows Fully Scheduled despite having no work. | ReportView shows No tasks to schedule for empty or completed-only valid workloads while retaining the domain status and counts. The existing UI flow asserts the new text. |

D6-001 and D6-002 are source-confirmed boundary defects. D6-003 is visible in prior simulator evidence. Fixes require execution on this revision. No data loss was established. Save-failure recovery and untouched CRUD paths remain open.

## Fixture coverage

Existing assertions are retained. The table maps fixtures to test source, not to current passing results.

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
- ios-cloud-preview retained the four artifact categories and original screenshot targets. The manifest adds two populated targets. Runtime skill effectiveness is unmeasured until CI executes.

## Verification, gates and version

Swift parser checks, Python AST parsing, actionlint and git diff --check passed. SwiftPM on the Windows host failed during manifest compilation before XCTest selection, including missing C headers, a VFS assertion and SwiftShims errors across retries. Ubuntu WSL had no Swift binary on PATH and the Docker engine was unavailable. The suite inventory is 17 core, five hosted, one UI and two upgrade probes. Zero tests ran locally. No Phase 6 workflow URL or artifacts exist yet. The full native run requires push and dispatch authorization.

G01, G19 and G20 are satisfied locally. G02–G18 are open for current native evidence and remaining workflow coverage. The existing 0.2.0 preview version is retained. Propose 0.3.0 only after functional milestone verification. Appetize and device results remain separate.

Before Phase 7, confirm the full ARM64 workflow and upgrades on the approved Phase 6 SHA, inspect the new PNGs and artifacts, close the remaining mandatory functional gaps and resolve any Critical or High defect.
