# Run and preview the iOS app

| What you want to see | Where to start |
| --- | --- |
| Screen design and interactions | [Interactive browser preview](../design/interface-preview.html) |
| Native app on a Mac | Xcode 16 or newer and an iPhone simulator |
| Native app from Windows | A simulator ZIP from GitHub Actions and [Appetize](https://appetize.io/) |

## Build and run on a Mac

1. Open `Temryva.xcodeproj` and select the **Temryva** scheme.
2. Select an iPhone simulator with iOS 17 or later and run the app.
3. In **Workload**, add a fictional course, task, and weekly study window. Open **Plan**, generate a preview, and approve it.
4. Confirm that **Today** shows the approved session. In **Plan**, open **Plan Lab**, make a change, and discard it. Confirm that the approved schedule stays intact.

## Preview an iOS build from Windows

1. Open the [iOS Simulator Preview workflow](https://github.com/Phonochron/Temryva/actions/workflows/ios-preview.yml). Select the branch or run that contains the version you want and check its commit SHA.
2. Download **Temryva-iOS-Simulator** from the run. Extract the outer archive and keep the inner `Temryva.zip` intact.
3. Sign in to Appetize and upload the inner ZIP to a disposable preview. Choose an iPhone on iOS 17 or later. [Appetize upload requirements](https://docs.appetize.io/platform/app-management/uploading-apps/ios)
4. Repeat the smoke test above using fictional data. Record the simulator version, tested commit, and result.

The latest recorded [Field Notes simulator run](https://github.com/Phonochron/Temryva/actions/runs/49128398668) predates the redesigned Today, Plan, and Workload screens.

## Find evidence and failures

| Artifact | What to check |
| --- | --- |
| `Temryva-iOS-Simulator` | The native ARM64 simulator ZIP |
| `ios-preview-screenshots` | Light and dark captures and their `manifest.json` |
| `ios-test-results` | Swift package results, XCTest bundles, and before/after upgrade snapshots |
| `ios-preview-logs` | Toolchain, build, launch, screenshot, and upgrade logs |

Start with the first failed workflow step. For boot failures compare `device.json`, `inventory.json`, and `boot.log`. For capture failures compare `capture.log` and `TemryvaUITests.log`. The screenshot suite needs the simulator capture helper used by the workflow. For data upgrades, check that the before and after snapshots match byte for byte.

On Windows, `swift test` can run the core package with a working Swift and MSVC C/C++ toolchain. A recent local attempt stopped before tests ran because the toolchain could not find `vcruntime.h`. Use macOS or the documented workflow for native app validation. [Verification history](../verification/README.md)
