# Native previews from Windows

## Manual Appetize smoke test

Download the [verified Temryva simulator artifact](https://github.com/Phonochron/Temryva/actions/runs/48966672121/artifacts/16613283300) and extract its outer archive. Upload the intact inner `Temryva.zip` to Appetize. Use a disposable preview and an iPhone running iOS 17 or later. [Appetize iOS upload requirements](https://docs.appetize.io/platform/app-management/uploading-apps/ios)

1. Launch and verify the Temryva title and the Planner, What-if and Settings tabs.
2. Add and save a fictional course, task and study window in Manage tasks and availability.
3. Generate a preview and verify the feasibility report opens.
4. Create and discard a What-if draft, then check that the saved inputs still match.
5. Record the preview identifier, device, runtime and result. Appetize execution is pending.

In [run 48966672121](https://github.com/Phonochron/Temryva/actions/runs/48966672121), both upgrade checks passed. Inspect the before and after JSON snapshots and the associated XCTest bundles in `ios-test-results`. The JSON snapshots should match byte for byte. See `upgrade.log` for the installation sequence and simulator container check.

## GitHub Actions

The [Phase 4.1 run](https://github.com/Phonochron/Temryva/actions/runs/48966672121) is the current native baseline. Phase 5 updates the development documentation only.

[Verified run 48961493489](https://github.com/Phonochron/Temryva/actions/runs/48961493489) produced nine 1206 × 2622 PNGs on iPhone 16 Pro with iOS 18.6. Compare the two 01-planner.png files first. The [report](phase-3-report.md) lists all four downloads and the visual checks. Trigger a new run if the artifacts expire.

Open [iOS Simulator Preview](https://github.com/Phonochron/Temryva/actions/workflows/ios-preview.yml), choose **Run workflow**, select main and confirm. Open the new run and check its SHA and simulator-build steps.

Sign in to GitHub and download artifacts under the run summary. Extract each outer archive with Explorer.

- Open `ios-preview-screenshots/manifest.json` and compare the listed light and dark PNGs with their intended screens. Missing or invalid entries indicate incomplete capture. Check for overlays and incorrect navigation even when PNG decoding succeeds.
- In `Temryva-iOS-Simulator`, keep the inner `Temryva.zip` intact. For optional interactive testing, sign in to Appetize, choose Upload, select that inner ZIP and launch an iPhone with iOS 17 or newer. Screenshot review needs no Appetize session.
- Inspect `ios-test-results` for SwiftPM and XCTest logs. Search for each PersistenceTests method and its outcome. Open extracted xcresult bundles in Xcode if available.
- In `ios-preview-logs`, start with the first failed step. Check toolchain and resolution logs before xcode-build.log. Compare device.json with inventory.json and boot.log if boot fails. Inspect launch.log and runtime.log for termination. Compare capture.log with TemryvaUITests.log for inaccessible controls or missing screenshot requests.

A failed run may contain partial artifacts. If an upload failed or timed out, inspect the job console. Rerun the workflow on the corrected commit and verify the SHA again.

## Troubleshooting observed failures

Keep the test architecture aligned with the ARM64 app if Xcode reports a missing x86_64 module. The UI test writes a request into its simulator container and waits for the host helper to remove it. Running this test alone in Xcode will time out. If capture stalls, compare the last PNG in capture.log with the request named in TemryvaUITests.log. The planner request includes switching back to light mode. For navigation failures, check which element was visible and hittable before interpreting the screenshot filename.
