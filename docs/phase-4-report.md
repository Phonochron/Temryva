# Phase 4 identity migration

**PASS for Phase 4.1 engineering verification.** Appetize runtime confirmation is pending. The provisional icon was approved for 0.2.0. Final visual identity will be reviewed in Phase 7.

| Reference category | Audit and disposition |
|---|---|
| User-facing branding | App.xcconfig sets Temryva as the display name. App/PlannerView.swift displays Temryva as the main title. README and the preview guide describe the new identity. Feature labels remain descriptive. |
| Internal technical identifiers | The project, shared scheme and product migrate from AdaptiveStudyPlanner to Temryva. Integration and UI targets become TemryvaTests and TemryvaUITests. Buildable UUIDs, StudyPlannerCore, iOS 17 minimum, and the existing app and test bundle identifiers are retained. PreviewUITests.swift retains its class name. |
| Build and test dependencies | The project resource phase includes App/Assets.xcassets. The scheme, target proxies, Tests.xcconfig host, PersistenceTests module import, CI build settings and test script point to the renamed products. CI reads bundle and executable identifiers from Info.plist and asserts the display name. |
| Historical verification | Phase 0–3 reports retain the original names. Compare `light/01-planner.png` in the [Phase 3 screenshots](https://github.com/Phonochron/Temryva/actions/runs/48961493489/artifacts/16611982127) and [Phase 4 screenshots](https://github.com/Phonochron/Temryva/actions/runs/48963457204/artifacts/16612397879). |
| External integrations | The Git remote and active documentation now use Phonochron/Temryva. No GitHub webhooks, deployments or Pages site were configured. No Appetize update was made. CI changes the application artifact to Temryva-iOS-Simulator and preserves the three evidence artifacts. |

The tracked project uses MARKETING_VERSION 0.1.0 at baseline. No separate release version policy was found. This milestone sets 0.2.0 in App.xcconfig. CHANGELOG.md records it as unreleased.

## Data and bundle identity

The current bundle identifier is `com.example.AdaptiveStudyPlanner`. Retaining it preserves the install identity when the signing team and entitlements match. SwiftData still uses the default local configuration and StoredPlanner schema. The module rename and existing-store upgrade remain untested. To verify an upgrade, install the baseline on a disposable simulator, save a course and schedule, then install the new product over it without uninstalling. Relaunch and compare the persisted records.

Changing to `dev.phonochron.temryva` would create a separate installation and sandbox. The old SwiftData store would remain in the old app's container. Retaining the identifier is the simplest way to keep access. If a new identifier is required and existing data matters, implement and verify export/import before retiring the old app. Physical devices need signing and provisioning for the new identifier. Review Appetize record and update behavior separately. Test targets would still need a host and UI target that resolve to the migrated app.

## Repository and icon approvals

The user authorized an in-place rename and retention of the application bundle identifier. The account had administrator permission and the target name returned 404 before the rename. GitHub renamed repository ID 1463914124 to Phonochron/Temryva with main still at `033d23ca92aac13b775e4aa763ce250cef898a89`. The local origin uses the new URL. The Phase 3 and Phase 4 runs and their artifact metadata remained accessible, and the Phase 4 app artifact downloaded successfully from the renamed repository. The repository ID, main baseline, and remote were verified after the rename.

The approved [calendar and progress concept](branding/calendar-progress-concept.png) is the provisional 0.2.0 icon. Xcode compiled the 1024 ? 1024 PNG. The downloaded bundle contained Assets.car, AppIcon60x60@2x.png at 120 ? 120, and CFBundleIconName AppIcon. The calendar silhouette remained recognizable in local 60, 40 and 20 px previews. The progress bars were less distinct at 20 px.

## Verification and rollback

[Run 48963457204](https://github.com/Phonochron/Temryva/actions/runs/48963457204) passed for commit `033d23ca92aac13b775e4aa763ce250cef898a89`. The ARM64 runner used Xcode 16.4 and Swift 6.1.2. Temryva installed and launched on an iPhone 16 Pro running iOS 18.6. Eleven Swift package tests, two SwiftData tests and one UI test passed.

All four artifacts were downloaded. The ZIP passed CRC validation. The app Info.plist confirmed Temryva 0.2.0, the existing bundle identifier and the simulator platform. The screenshot manifest lists all eight targets and nine captured PNGs at 1206 × 2622. The main light screenshot displays the Temryva title.

| Download | Archive bytes |
|---|---:|
| [Temryva-iOS-Simulator](https://github.com/Phonochron/Temryva/actions/runs/48963457204/artifacts/16612266854) | 337,682 |
| [ios-preview-screenshots](https://github.com/Phonochron/Temryva/actions/runs/48963457204/artifacts/16612397879) | 1,671,598 |
| [ios-test-results](https://github.com/Phonochron/Temryva/actions/runs/48963457204/artifacts/16612164091) | 563,045 |
| [ios-preview-logs](https://github.com/Phonochron/Temryva/actions/runs/48963457204/artifacts/16612303167) | 498,979 |

## Phase 4.1 regression evidence

[Run 48966672121](https://github.com/Phonochron/Temryva/actions/runs/48966672121) passed on commit `3f28a1c877bbec96b0d5b1ac0c54cf899b4a9983`. Eleven package tests, two SwiftData regression tests, one UI test and both hosted upgrade probes passed. Native ARM64 build, ZIP integrity, installation and launch passed on iPhone 16 Pro with iOS 18.6. The screenshot manifest recorded eight screens and nine PNGs at 1206 ? 2622, including both planner appearances.

The first [run 48965465453](https://github.com/Phonochron/Temryva/actions/runs/48965465453) seeded 0.1.0 but stopped at the upgrade handoff. The successful retry showed that simulator installation changes the absolute sandbox path. The corrected check compares the original snapshot in the relocated directory before launching 0.2.0. The 0.2.0 hosted probe opened the SwiftData store and matched the persisted course, task, availability, and approved 60-minute schedule. No uninstall or store reset occurred. The two downloaded snapshots matched byte for byte and had SHA-256 `9d41889715e83c13aaac95d66a968e21064d934195a372777b7c5e50af711169`.

| Downloaded artifact | Archive bytes |
|---|---:|
| [Temryva-iOS-Simulator](https://github.com/Phonochron/Temryva/actions/runs/48966672121/artifacts/16613283300) | 343,777 |
| [ios-preview-screenshots](https://github.com/Phonochron/Temryva/actions/runs/48966672121/artifacts/16614137524) | 1,659,497 |
| [ios-test-results](https://github.com/Phonochron/Temryva/actions/runs/48966672121/artifacts/16614177486) | 697,059 |
| [ios-preview-logs](https://github.com/Phonochron/Temryva/actions/runs/48966672121/artifacts/16613693755) | 511,234 |

The test artifact preserves four XCTest result bundles and both JSON snapshots. The upgrade evidence covers a disposable iOS 18.6 simulator with fictional data. Physical-device upgrades and Appetize execution were not tested. The [Windows preview guide](ios-preview-guide.md) documents the manual Appetize check.

If a published branding commit must be rolled back, revert it with a normal commit and rerun the workflow. Keep the installed app and its store intact. If the repository rename must be reversed, rename the same repository back if the old name is available, restore origin and consumer URLs, and verify the repository ID and Actions history. Do not force push, uninstall the app or reset a user store as a rollback step.
