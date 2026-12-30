# Scheduling and storage

## How data moves

```mermaid
flowchart LR
  UI["SwiftUI<br/>Inputs and drafts"] --> Core["StudyPlannerCore<br/>Validate and schedule"]
  Core --> UI
  UI -->|"Save, Approve, or Apply"| Store["PlannerStore"]
  Store --> Data["SwiftData<br/>Versioned snapshot"]
```

| Code | Responsibility |
| --- | --- |
| `Models.swift` | Codable input, schedule, and saved-state types |
| `Scheduler.swift` | Validates input, calculates usable time, and places sessions |
| `Scenario.swift` | Compares a draft with its baseline and rejects an outdated Apply |
| `PlannerStore.swift` | Reads and writes the saved planner snapshot |

Pass the planning instant and time zone explicitly so the same input produces the same result. Keep draft state in the views and scheduling rules in the core package.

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

The [verification index](../verification/README.md) links to scheduling, storage upgrade, and simulator reports by topic. The [technical plan](../../plan.md) defines the 100-task performance benchmark, which still needs measurement on a physical iPhone.
