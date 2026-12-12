# Phase 0–1: iOS repository recovery and cloud build

Decision: **PASS** for the Phase 1 cloud build criteria. Appetize execution and app-hosted SwiftData integration tests remain unverified.

## Verified repository findings

- The working tree was clean at the start; `main` was at `395dd97` and its configured remote is `Phonochron/Aerunvi-02`.
- The Xcode project declares iOS 17.0 and Swift language version 6.0 for both Debug and Release. The root Swift package uses tools version 6.0 and declares iOS 17 and macOS 14, with no external package dependencies.
- The shared scheme is well-formed XML and references the existing application and test target identifiers. The project links the local `StudyPlannerCore` product from the repository root into both targets. Xcode resolved the package and built the app using the shared scheme in the successful run.
- SwiftData is used for a versioned JSON snapshot in `StoredPlanner`; the app creates a local container with CloudKit disabled and surfaces startup errors. The deployment target meets SwiftData's iOS 17 requirement. Persistence behavior and migration have not been verified on iOS.
- Eleven pure Swift XCTest methods cover scheduler behavior, boundaries, state isolation and serialization. Two app-hosted SwiftData tests cover disk reload/discard and in-memory apply. The new workflow runs the package tests; it does not run the simulator-hosted integration tests.

## Suspected or unverified issues

- The app and its SwiftData macros compiled with Xcode 16.4 and Swift 6.1.2. Runtime behavior and the separate app-hosted test target remain unverified.
- The scheme's test target and SwiftData disk reload need a separate simulator test run. The workflow builds the app, not the integration tests, and does not exercise app launch or UI flows.
- Runner images and their default Xcode installations change. The workflow reports actual versions; a successful run is needed to establish the selected image's compatibility. Repository metadata confirmed the repository is public; `macos-15` is a standard GitHub-hosted ARM runner.
- Simulator ZIP acceptance and execution on Appetize remain untested; no automatic upload is configured.

## Changes

- `.github/workflows/ios-preview.yml`: manual macOS ARM workflow, version reporting, package resolution and tests, unsigned simulator build, bundle/ARM64/simulator-platform checks, ZIP packaging and artifact uploads; diagnostic logs are uploaded even after a failed preceding step.
- `docs/phase-0-1-report.md`: audit and current evidence.

## Verification and evidence

- Scheme XML parsing and target identifier inspection: passed locally. `git diff --check` reported no whitespace issues for tracked changes; the new files were separately checked after creation.
- Local Swift 6.4.2 Windows `swift test`: failed before tests during manifest compilation because the default Clang module cache was inaccessible. Retrying with a workspace cache and the documented native backend progressed past that error but failed because `stdlib.h` was unavailable in the shell's Windows toolchain environment. Neither result establishes a source-code test failure or a passing test run.
- GitHub CLI authentication, repository access, public visibility, and standard `macos-15` runner were confirmed. The initial [run 48953865839](https://github.com/Phonochron/Aerunvi-02/actions/runs/48953865839) passed 11 tests and built the app, but packaging failed due to the `lipo` argument order. This was fixed without bypassing tests.
- [Successful run 48954054852](https://github.com/Phonochron/Aerunvi-02/actions/runs/48954054852) built commit `b974431`: runner architecture `arm64`, Xcode 16.4, Apple Swift 6.1.2 and iOS Simulator SDK 18.5. All 11 package tests passed; the simulator build succeeded. `file` and `lipo` identified an ARM64 Mach-O executable; `vtool` reported `IOSSIMULATOR`, minimum iOS 17.0 and SDK 18.5.
- The artifact `AdaptiveStudyPlanner-iOS-Simulator` is available on the successful run page (GitHub artifact size 337,444 bytes; ID 16608516476). It was downloaded: its `AdaptiveStudyPlanner.zip` is 340,984 bytes, passed ZIP integrity validation, and contains `AdaptiveStudyPlanner.app/Info.plist` and its executable. `ios-preview-logs` contains diagnostic logs. Artifact retention is governed by GitHub.
- GitHub warned that checkout and upload-artifact v4 target deprecated Node.js 20 and are currently forced to Node.js 24; monitor future action compatibility. No simulator launch or Appetize upload was performed.

## Next verification

Separately execute the scheme's SwiftData integration tests and launch the app on an available simulator. Test Appetize upload and execution before claiming compatibility.

References: [GitHub-hosted runner specifications](https://docs.github.com/en/actions/reference/runners/github-hosted-runners), [Appetize iOS upload requirements](https://docs.appetize.io/platform/app-management/uploading-apps/ios).
