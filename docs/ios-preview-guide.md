# Native previews from Windows

After the Phase 3 workflow reaches main, open [iOS Simulator Preview](https://github.com/Phonochron/Aerunvi-02/actions/workflows/ios-preview.yml), choose **Run workflow**, select main and confirm. Open the new run and check its SHA and simulator-build steps.

Sign in to GitHub and download artifacts under the run summary. Extract each outer archive with Explorer.

- Open `ios-preview-screenshots/manifest.json` and compare the listed light and dark PNGs with their intended screens. Missing or invalid entries indicate incomplete capture. Check for overlays and incorrect navigation even when PNG decoding succeeds.
- In `AdaptiveStudyPlanner-iOS-Simulator`, keep the inner `AdaptiveStudyPlanner.zip` intact. For optional interactive testing, sign in to Appetize, choose Upload, select that inner ZIP and launch an iPhone with iOS 17 or newer. Screenshot review needs no Appetize session.
- Inspect `ios-test-results` for SwiftPM and XCTest logs. Search for each PersistenceTests method and its outcome. Open extracted xcresult bundles in Xcode if available.
- In `ios-preview-logs`, start with the first failed step. Check toolchain and resolution logs before xcode-build.log. Compare device.json with inventory.json and boot.log if boot fails. Inspect launch.log and runtime.log for termination. Compare capture.log with PreviewUITests.log for inaccessible controls or missing screenshot requests.

A failed run may contain partial artifacts. If an upload failed or timed out, inspect the job console. Rerun the workflow on the corrected commit and verify the SHA again.
