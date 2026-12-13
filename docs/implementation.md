# Implementation and maintenance contract

## Ownership

`Models.swift` contains Codable value types. `Scheduler.swift` owns validation, availability expansion, blocked-time subtraction, deadline capacity checks and placement. `Scenario.swift` owns baseline isolation and revision-checked Apply. `PlannerStore.swift` loads/saves the whole state and exposes user actions; views keep transient form/preview state locally. Change these boundaries only when a concrete feature requires it.

Keep scheduling logic out of SwiftUI and SwiftData. Pass an explicit start instant and time-zone identifier; never read the clock inside the scheduler. Add a focused regression test for every scheduling bug. Avoid extracting a class or protocol for each small operation.

## Scheduling rules

- Gregorian calendar with the selected IANA time zone; horizon ends 14 calendar days after the start, not a fixed 336 hours across DST.
- Foundation resolves nonexistent spring-forward times forward and selects its default occurrence for repeated fall-back times. Sessions use real elapsed minutes. DST is covered by a core test.
- Availability repeats weekly, uses Sunday=1 through Saturday=7 and local minutes 0...1440. Each window stays within one day. Overlapping/touching availability is unioned before counting capacity.
- One-off commitments accept absolute date ranges. Weekly commitments stay within a local day and repeat from the initial date forward. Split recurring overnight commitments into separate entries.
- Intervals are `[start, end)`. Availability is clipped to planning start and horizon; blocked intervals are removed. Work is never placed after its deadline.
- Tasks use earliest deadline, then higher priority, then lexical UUID order. Completed tasks are excluded. Overdue remaining work is unscheduled and explained. Tasks due after the horizon are counted separately and excluded from workload metrics.
- Sessions have minimum 30 and maximum 60 real minutes. Rebalance the penultimate chunk where possible so the last chunk is valid. Do not exceed the maximum to absorb a short tail. Work that cannot meet the minimum remains unscheduled.
- A capacity proof compares cumulative remaining work due by each deadline with unioned free capacity before that deadline. This is a necessary bound, not an optimality claim. Otherwise incomplete placement is `Needs Adjustment`.
- Validate titles, course references, durations, duplicate course/task IDs, session settings and windows before scheduling. The current input limit is 1000 tasks; estimate is at most 525600 minutes per task. The proposed performance target concerns 100 tasks and remains unmeasured on iOS.

## User-controlled state

Generate creates a preview. The store approves only if the captured input, revision, report time zone and planning day still match. Updating input retains the approved plan and marks it stale. Planner also flags plans created outside the current day in the selected planning time zone. It never silently regenerates the approved schedule.

A scenario contains copied input, baseline revision and a fixed planning context. Baseline and proposed metrics use that same context. The baseline comparison is freshly evaluated from current input, rather than comparing against an older plan generated at a different time. Session changes count removed plus added `(task, start, end)` entries; a moved session counts as one removal and one addition.

Draft edits and Discard never write to SwiftData. Apply rejects an outdated baseline or invalid input, then saves input, approved plan and incremented revision as one snapshot. A failed save restores the prior in-memory payload. Storage/decode errors are displayed; saved data is never automatically reset. Schema version 1 is explicit; introduce migration before changing persisted fields incompatibly.

## Verification

[Phase 4.1 run 48966672121](https://github.com/Phonochron/Temryva/actions/runs/48966672121) verified native ARM64 build and launch, 11 core tests, two SwiftData tests, one XCUITest and two in-place upgrade probes. The nine screenshots cover eight UI targets. The approved schedule and input matched across simulator versions 0.1.0 and 0.2.0. The [Phase 4 report](phase-4-report.md) preserves the workflow and artifact evidence.

Eleven core tests passed historically on Windows. A later Windows toolchain attempt could not execute tests. See README.md and the Phase 0?1 report for the distinction.

Core deterministic fixtures are finite. Phase 6.1 verified populated planner and scenario flows, read-only save failure, selected-zone boundaries and the unchanged simulator upgrade path. See the [functional audit](phase-6-report.md). Broader accessibility, Dynamic Type and offline-device checks remain separate. The proposed 100-task target remains unmeasured. Latest Appetize execution and physical-device upgrade remain unverified. Usability and competitor research were not performed. See spec.md, plan.md and tasks.md for acceptance, benchmark conditions and follow-up work.
