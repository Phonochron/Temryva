# Phase 0–1: iOS repository recovery and cloud build

Decision: **PARTIAL PASS** — the workflow is prepared, but no GitHub Actions run has verified the package tests, simulator build, bundle, binary, or downloadable artifact.

## Verified repository findings

- The working tree was clean at the start; `main` was at `395dd97` and its configured remote is `Phonochron/Aerunvi-02`.
- The Xcode project declares iOS 17.0 and Swift language version 6.0 for both Debug and Release. The root Swift package uses tools version 6.0 and declares iOS 17 and macOS 14, with no external package dependencies.
- The shared scheme is well-formed XML and references the existing application and test target identifiers. The project links the local `StudyPlannerCore` product from the repository root into both targets. Xcode itself has not validated the project or scheme here.
- SwiftData is used for a versioned JSON snapshot in `StoredPlanner`; the app creates a local container with CloudKit disabled and surfaces startup errors. The deployment target meets SwiftData's iOS 17 requirement. Persistence behavior and migration have not been verified on iOS.
- Eleven pure Swift XCTest methods cover scheduler behavior, boundaries, state isolation and serialization. Two app-hosted SwiftData tests cover disk reload/discard and in-memory apply. The new workflow runs the package tests; it does not run the simulator-hosted integration tests.

## Suspected or unverified issues

- SwiftUI, SwiftData macros, actor isolation and the app-hosted test target may still expose Xcode/Swift 6 compilation or runtime errors. Static inspection and Windows compiler checks cannot establish Apple-platform compatibility.
- The scheme's test target and SwiftData disk reload need a separate simulator test run. The workflow builds the app, not the integration tests, and does not exercise app launch or UI flows.
- Runner images and their default Xcode installations change. The workflow reports actual versions; a successful run is needed to establish the selected image's compatibility. Repository metadata confirmed the repository is public; `macos-15` is a standard GitHub-hosted ARM runner.
- Simulator ZIP acceptance and execution on Appetize remain untested; no automatic upload is configured.

## Changes

- `.github/workflows/ios-preview.yml`: manual macOS ARM workflow, version reporting, package resolution and tests, unsigned simulator build, bundle/ARM64/simulator-platform checks, ZIP packaging and artifact uploads; diagnostic logs are uploaded even after a failed preceding step.
- `docs/phase-0-1-report.md`: audit and current evidence.

## Verification and evidence

- Scheme XML parsing and target identifier inspection: passed locally. `git diff --check` reported no whitespace issues for tracked changes; the new files were separately checked after creation.
- Local Swift 6.4.2 Windows `swift test`: failed before tests during manifest compilation because the default Clang module cache was inaccessible. Retrying with a workspace cache and the documented native backend progressed past that error but failed because `stdlib.h` was unavailable in the shell's Windows toolchain environment. Neither result establishes a source-code test failure or a passing test run.
- Xcode, iOS Simulator build, integration tests, generated bundle and binary architecture: not run on Windows. GitHub CLI authentication and repository access were confirmed outside the restricted sandbox. No workflow run ID, successful build log or downloadable artifact exists yet.
- Workflow YAML and command structure were reviewed locally; GitHub Actions validation and execution remain pending. The intended successful-run artifact is `AdaptiveStudyPlanner-iOS-Simulator`, containing `AdaptiveStudyPlanner.zip`; diagnostic artifact is `ios-preview-logs`, both on the workflow run page.

## Next verification

Push the reviewed files, run **iOS Simulator Preview** manually in GitHub Actions, inspect the test and build logs, and download the artifact. Resolve any actual failures without skipping tests. Separately execute the scheme's SwiftData integration tests on an available simulator. Update this report with the run URL, toolchain, results and artifact evidence.

References: [GitHub-hosted runner specifications](https://docs.github.com/en/actions/reference/runners/github-hosted-runners), [Appetize iOS upload requirements](https://docs.appetize.io/platform/app-management/uploading-apps/ios).
