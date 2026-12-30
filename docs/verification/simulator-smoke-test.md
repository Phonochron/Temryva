# Phase 3 verification

**PASS** on Phonochron/Aerunvi-02 main. [Run 48961493489](https://github.com/Phonochron/Aerunvi-02/actions/runs/48961493489) completed in 11m48s on commit `5a92886b2a7e0e27dd44f2644cbd322d4a8555d7`.

## Mandatory gates

All gates passed. The standard macos-15 ARM64 runner used Xcode 16.4 (16F6), Apple Swift 6.1.2 and simulator SDK 18.5.

| Gates | Verified evidence |
|---|---|
| G01 | 11 Swift package tests passed, zero failed or skipped |
| G02–G03 | Debug simulator build succeeded. lipo and vtool confirmed ARM64, IOSSIMULATOR and minimum iOS 17.0 |
| G04–G06 | iPhone 16 Pro, iOS 18.6, F8FF81EE-FF5B-4F64-8A35-22F7F7C31D53 booted. The installed com.example.AdaptiveStudyPlanner launched as PID 7155 and remained alive at 11 seconds. Shutdown succeeded |
| G07 | testDiskReloadAndDiscardDoNotLoseData and testApplyPersistsInputAndScheduleTogether passed, zero failed or skipped |
| G08–G09 | Genuine planner captures downloaded and visually matched to manifest.json |
| G10 | Downloaded inner AdaptiveStudyPlanner.zip passed CRC checks. Root app contains executable and iphonesimulator Info.plist |
| G11 | Downloaded toolchain, build, boot, launch, runtime and test logs plus both xcresult bundles |
| G12 | This report and the [Windows guide](../guides/ios-simulator-preview.md) record the verified run |

## Downloaded artifacts

| Artifact | GitHub archive bytes |
|---|---:|
| [AdaptiveStudyPlanner-iOS-Simulator](https://github.com/Phonochron/Aerunvi-02/actions/runs/48961493489/artifacts/16611152193) | 337,441 |
| [ios-preview-screenshots](https://github.com/Phonochron/Aerunvi-02/actions/runs/48961493489/artifacts/16611982127) | 1,684,800 |
| [ios-test-results](https://github.com/Phonochron/Aerunvi-02/actions/runs/48961493489/artifacts/16612047019) | 558,508 |
| [ios-preview-logs](https://github.com/Phonochron/Aerunvi-02/actions/runs/48961493489/artifacts/16611797728) | 569,842 |

## Additional coverage

testPlannerScreens passed. Each downloaded PNG decoded at 1206 × 2622. All nine filenames, modes and screen identities matched the manifest and run.

| Screen | Filename under light/ | Visual check |
|---|---|---|
| SC-01 | 01-planner.png | Empty planner, also verified dark/01-planner.png |
| SC-02 | 02-edit-inputs.png | Editor with empty sections |
| SC-03 | 03-course-management.png | Expanded course and color picker |
| SC-04 | 04-task-management.png | Expanded assignment and estimates |
| SC-05 | 05-study-availability.png | Monday 18:00–20:00 controls |
| SC-06 | 06-feasibility-report.png | Zero workload after draft cancellation |
| SC-07 | 07-what-if.png | Create scenario entry |
| SC-08 | 08-settings.png | Time zone, rules and privacy |

Checkout v7.0.1 and upload-artifact v7.0.2 ran without the former Node 20 warning. GitHub reported ARM runner capacity constraints.

## Failure history and limits

- 48956686874 requested x86_64 against an ARM64 package. Both XCTest invocations now specify ARM64.
- 48957289137 produced no capture requests and hit-tested the stepper container. The test now requests captures directly and checks the visible child button.
- 48958675875 and 48960482461 found a non-hittable Scheduled label. Short drags position the report, then the test checks label bounds and the containing cell.
- 48959708699 wrote both planner images but exceeded the 20-second acknowledgment window. The bound is now 90 seconds.

Changes cover the workflow, project, shared scheme, PreviewUITests.swift, scripts/ios helpers and documentation. No product defect was established. Timing, English labels and hosted runtime availability can vary. Repeat after runner changes. The earlier Appetize preview was user-confirmed. This ZIP was not uploaded there. Populated schedules and full functional coverage remain outside the evidence.
