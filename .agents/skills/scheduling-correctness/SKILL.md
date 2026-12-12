---
name: scheduling-correctness
description: Use for scheduler invariants, interval math, capacity evidence and calendar edge cases.
---

# scheduling-correctness

## Activation and responsibility

Use for scheduler invariants, interval math, capacity evidence and calendar edge cases.

## Required context and repository paths

Read the scoped requirement and task. Inspect Sources/StudyPlannerCore/Scheduler.swift, Sources/StudyPlannerCore/Scenario.swift, Tests/StudyPlannerCoreTests/SchedulerTests.swift.

## Engineering workflow

Fix the planning instant, zone and IDs. Build minimal cases for union, subtraction, deadlines, DST and short tails. Verify workload sums and deadline-prefix evidence separately from placement.

## Validation checklist

- Check determinism, non-overlap, allowed intervals, session bounds and honest classifications.

## Anti-patterns

Treating heuristic failure as Over Capacity or assuming every local day lasts 24 hours.

## Definition of done

Fixtures establish the relevant invariants and explain any unscheduled work.
