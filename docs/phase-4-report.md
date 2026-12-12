# Phase 4 identity migration

**PARTIAL PASS.** Local changes target Temryva 0.2.0. The remote main baseline remains `7bb21c4edb58c1ce5a02f0280ddf21e8ce751c13`. Phase 4 cloud execution and visual evidence are pending approval to push.

| Reference category | Audit and disposition |
|---|---|
| User-facing branding | App.xcconfig sets Temryva as the display name. App/PlannerView.swift displays Temryva as the main title. README and the preview guide describe the new identity. Feature labels remain descriptive. |
| Internal technical identifiers | The project, shared scheme and product migrate from AdaptiveStudyPlanner to Temryva. Integration and UI targets become TemryvaTests and TemryvaUITests. Buildable UUIDs, StudyPlannerCore, iOS 17 minimum, and the existing app and test bundle identifiers are retained. PreviewUITests.swift retains its class name. |
| Build and test dependencies | The project resource phase includes App/Assets.xcassets. The scheme, target proxies, Tests.xcconfig host, PersistenceTests module import, CI build settings and test script point to the renamed products. CI reads bundle and executable identifiers from Info.plist and asserts the display name. |
| Historical verification | Phase 0–3 reports and run links retain the original names. The [Phase 3 screenshots](https://github.com/Phonochron/Aerunvi-02/actions/runs/48961493489/artifacts/16611982127) are the before evidence. After screenshots require a Phase 4 run. |
| External integrations | Git remote, GitHub URLs and existing Appetize records retain Aerunvi-02 until approval. CI changes the application artifact to Temryva-iOS-Simulator and preserves the three evidence artifacts. |

The tracked project uses MARKETING_VERSION 0.1.0 at baseline. No separate release version policy was found. This milestone sets 0.2.0 in App.xcconfig. CHANGELOG.md records it as unreleased.

## Data and bundle identity

The current bundle identifier is `com.example.AdaptiveStudyPlanner`. Retaining it preserves the install identity when the signing team and entitlements match. SwiftData still uses the default local configuration and StoredPlanner schema. The module rename and existing-store upgrade remain untested. To verify an upgrade, install the baseline on a disposable simulator, save a course and schedule, then install the new product over it without uninstalling. Relaunch and compare the persisted records.

Changing to `dev.phonochron.temryva` would create a separate installation and sandbox. The old SwiftData store would remain in the old app's container. Retaining the identifier is the simplest way to keep access. If a new identifier is required and existing data matters, implement and verify export/import before retiring the old app. Physical devices need signing and provisioning for the new identifier. Review Appetize record and update behavior separately. Test targets would still need a host and UI target that resolve to the migrated app.

## Repository and icon approvals

The GitHub connector reported public visibility, main as default branch, repository ID 1463914124 and administrator access. Phonochron/Temryva returned 404. Confirm name availability at rename time because a 404 alone is insufficient. Local origin and remote main currently match the baseline. No Phase 4 approvals have been granted for push, repository rename, bundle identifier or final icon.

After explicit approval, rename the existing repository in GitHub settings, then update origin with `git remote set-url origin https://github.com/Phonochron/Temryva.git`. Confirm repository ID, main SHA, issues, Actions history, artifact links, and workflow dispatch. Review GitHub links, branch protections, badges, webhooks and external consumers before switching their URLs. The in-place rename preserves the repository history.

The [calendar and progress concept](branding/calendar-progress-concept.png) is an original 1024 × 1024 review image. The catalog contains an unassigned AppIcon slot. The concept is outside the app bundle and the production icon is pending review.

## Verification and rollback

G01, G02 and G13 have local evidence. The persistence source and configuration are unchanged for G05, with upgrade validation pending. Local Swift parsing, scheme-to-project reference checks, catalog JSON parsing and actionlint passed. G03–G04 require Xcode execution. G06 requires the approved rename. G07–G12 require the Phase 4 workflow and downloaded evidence. No Phase 4 test counts, run URL, artifacts or after screenshots are available yet. The new ZIP still needs a separate Appetize execution test.

If a published branding commit must be rolled back, revert it with a normal commit and rerun the workflow. Keep the installed app and its store intact. If the repository rename must be reversed, rename the same repository back if the old name is available, restore origin and consumer URLs, and verify the repository ID and Actions history. Do not force push, uninstall the app or reset a user store as a rollback step.
