# Phase 4 identity migration

**PARTIAL PASS.** Temryva 0.2.0 passed the simulator verification pipeline. The repository rename is verified. Final icon approval, upgrade CI and the Appetize smoke test remain pending.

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

The user authorized an in-place rename and retention of the application bundle identifier. The account had administrator permission and the target name returned 404 before the rename. GitHub renamed repository ID 1463914124 to Phonochron/Temryva with main still at `033d23ca92aac13b775e4aa763ce250cef898a89`. The local origin uses the new URL. The Phase 3 and Phase 4 runs and their artifact metadata remained accessible, and the Phase 4 app artifact downloaded successfully from the renamed repository. The icon remains subject to separate approval.

The [calendar and progress concept](branding/calendar-progress-concept.png) is an original 1024 × 1024 review image. The catalog contains an unassigned AppIcon slot. The concept is outside the app bundle and the production icon is pending review.

## Verification and rollback

[Run 48963457204](https://github.com/Phonochron/Temryva/actions/runs/48963457204) passed for commit `033d23ca92aac13b775e4aa763ce250cef898a89`. The ARM64 runner used Xcode 16.4 and Swift 6.1.2. Temryva installed and launched on an iPhone 16 Pro running iOS 18.6. Eleven Swift package tests, two SwiftData tests and one UI test passed.

All four artifacts were downloaded. The ZIP passed CRC validation. The app Info.plist confirmed Temryva 0.2.0, the existing bundle identifier and the simulator platform. The screenshot manifest lists all eight targets and nine captured PNGs at 1206 × 2622. The main light screenshot displays the Temryva title.

| Download | Archive bytes |
|---|---:|
| [Temryva-iOS-Simulator](https://github.com/Phonochron/Temryva/actions/runs/48963457204/artifacts/16612266854) | 337,682 |
| [ios-preview-screenshots](https://github.com/Phonochron/Temryva/actions/runs/48963457204/artifacts/16612397879) | 1,671,598 |
| [ios-test-results](https://github.com/Phonochron/Temryva/actions/runs/48963457204/artifacts/16612164091) | 563,045 |
| [ios-preview-logs](https://github.com/Phonochron/Temryva/actions/runs/48963457204/artifacts/16612303167) | 498,979 |

G01–G05 and G07–G13 have evidence for the current branding build, including asset catalog integration with the unassigned icon slot. G06 passed after the in-place repository rename. Persistence tests verify behavior on the new build. The Phase 4.1 upgrade probe builds the pinned 0.1.0 test host, seeds a fictional course, task, availability window and approved 60-minute schedule, and compares snapshots after installing 0.2.0 in the same disposable simulator container. It awaits its first GitHub Actions run. Appetize execution remains unverified.

If a published branding commit must be rolled back, revert it with a normal commit and rerun the workflow. Keep the installed app and its store intact. If the repository rename must be reversed, rename the same repository back if the old name is available, restore origin and consumer URLs, and verify the repository ID and Actions history. Do not force push, uninstall the app or reset a user store as a rollback step.
