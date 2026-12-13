# Temryva

Temryva 0.2.0 is a native iOS study planner with the Field Notes design and Temryva Monogram icon. [Phase 4.1 CI](https://github.com/Phonochron/Temryva/actions/runs/48966672121) passed all 14 regression tests and both upgrade checks. Appetize runtime verification is pending.

An offline iPhone planner that compares academic workload with available study time. Swift 6, SwiftUI, SwiftData; iOS 17 minimum. No third-party runtime dependencies.

The [Phase 1 build](https://github.com/Phonochron/Temryva/actions/runs/48954054852) passed 11 package tests and produced an ARM64 simulator ZIP. The user confirmed a browser preview. See the [Windows preview guide](docs/ios-preview-guide.md) and [Phase 3 evidence](docs/phase-3-report.md) for automated runtime coverage.

## Project specifications

The [Phase 7 report](docs/phase-7-report.md) records native simulator, design and accessibility results, including the focused Planner diagnosis and any remaining closure gates.

See [constitution](constitution.md), [product specification](spec.md), [technical plan](plan.md) and [task backlog](tasks.md). [Phase 5 audit](docs/phase-5-report.md) records current evidence and gaps.

The [Phase 6 audit](docs/phase-6-report.md) records the correctness changes, native test evidence and scope limits.

## Run on macOS

1. Open `Temryva.xcodeproj` in Xcode 16 or newer with an installed iOS Simulator runtime.
2. Select the `Temryva` scheme and an available iPhone Simulator, then Run. Use compatible signing for physical-device testing. Follow the identity approval rules before changing the bundle identifier.
3. Choose **Manage tasks and availability**. Add a course, a task and study windows before its deadline; Save.
4. Generate a 14-day preview, inspect its explanation and Approve it.
5. In What-if, create a scenario, edit its inputs and compare results. Apply saves both input and schedule; Discard leaves saved data untouched.
6. Run PersistenceTests from the Xcode Test navigator and `swift test` at the repository root. Run the screenshot suite through [iOS Simulator Preview](docs/ios-preview-guide.md). It requires the workflow's capture helper and a disposable simulator.

## Test the core on Windows

Run PowerShell from this folder:

```powershell
$env:CLANG_MODULE_CACHE_PATH = Join-Path $env:TEMP 'StudyPlanner-ModuleCache'
swift test --build-system native -j 2 -Xswiftc -module-cache-path -Xswiftc $env:CLANG_MODULE_CACHE_PATH
```

The native backend workaround passed 11 tests in an earlier Windows environment. A later Phase 0?1 retry failed before tests ran due to module-cache permissions and missing standard headers. These commands are a historical workaround, not a fresh Windows result. The latest verified package result is from macOS CI.

## Structure

```text
Sources/StudyPlannerCore/   Value models, deterministic scheduler, scenario transactions
Tests/StudyPlannerCoreTests/ Scheduling and state-isolation tests
App/                        SwiftUI screens and one observable persistence store
AppTests/                   SwiftData integration tests (Mac only)
Temryva.xcodeproj/ iOS app, test target and shared scheme
docs/implementation.md      Rules, design choices and verification checklist
```

The UI knows about the core; the core imports only Foundation. `PlannerStore` owns saved state and is the only SwiftData boundary. Input forms edit local copies. There are no repository protocols, service containers or feature packages to maintain before they are needed.

## Current limits

- This deterministic heuristic is not a global optimizer. `Over Capacity` requires a deadline-prefix capacity proof; unsuccessful placements without such proof are `Needs Adjustment`.
- Sessions are 30–60 minutes. A final chunk is rebalanced when possible; work below 30 minutes stays unscheduled. Split overnight recurring windows at midnight.
- The horizon is 14 local calendar days from an explicit planning instant. Later deadlines are excluded and counted separately. Weekly commitments repeat from their initial local date forward.
- The three tabs combine workload entry, planner, what-if and settings; a separate dashboard adds no MVP behavior.
- SwiftData stores one versioned snapshot. For this bounded MVP that makes Apply atomic and avoids two competing model graphs. Large histories or independent queries would justify normalized persistence models and a migration.
- The provisional icon and screenshot automation are verified in CI. Final visual identity, populated schedule UI coverage, full functional and accessibility checks, the device performance target, usability sessions and physical-device upgrade remain pending. No backend, accounts, calendar sync or AI features are included.
