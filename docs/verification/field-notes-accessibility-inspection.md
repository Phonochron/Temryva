# Phase 7.3 Mac accessibility lab

**PARTIAL PASS.** This procedure is prepared for T7-002 and NFR-A11Y-001. Interactive findings are pending. Use the checkpoint PNGs, hierarchies and audit summary from the [Phase 7.2 diagnostic export](https://github.com/Phonochron/Temryva/actions/runs/49125711664/artifacts/16680803532) as positioning references. The [Phase 7 report](field-notes-design-and-accessibility.md) retains prior results.

## Set up the baseline

On a Mac, create a clean checkout and pin the application commit used by [regression run 49128398668](https://github.com/Phonochron/Temryva/actions/runs/49128398668).

```bash
git clone https://github.com/Phonochron/Temryva.git Temryva-a11y-lab
cd Temryva-a11y-lab
git switch --detach 61528c34a1b17b9ead7ca18104b83b5a99b7b778
git rev-parse HEAD
xcodebuild -version
open Temryva.xcodeproj
```

Use Xcode 16.4 (16F6) and the shared **Temryva** scheme. Create or select a disposable **iPhone 16 Pro, iOS 18.6 (22G86)** simulator with no saved Temryva data. Use portrait, Light appearance and English for matching control labels. Match the reference viewport of 402 × 874 pt. Record any environment differences. Keep the simulator and planner time zones consistent and complete the fixture on the same local planning day.

## Seed the fixture

1. Run Temryva at standard text size. Open **Manage tasks and availability**.
2. Tap **Add course** and **Add task** once each. Keep the defaults. The sole course is **New course** and the sole task is **New assignment**, assigned to that course, incomplete, medium priority, with 60 estimated minutes and 60 remaining minutes. The default deadline is 24 hours after creation. Record the displayed deadline and time zone. Leave study windows and commitments empty.
3. Save. Generate a 14-day preview and confirm **Over Capacity**, zero available minutes and 60 required minutes. Tap **Approve this plan**. Keep this approval throughout the lab.
4. In Simulator Settings, open **Accessibility → Display & Text Size → Larger Text**, enable **Larger Accessibility Sizes**, and move the slider to its maximum. Return to Planner. The reference category is `UICTContentSizeCategoryAccessibilityXXXL` (SwiftUI `.accessibility5`). Save a screenshot of the Settings slider. If the app does not reflect the change, relaunch it. Apply the setting again after returning from standard size later in the procedure.

## Audit the three checkpoints

In Xcode, choose **Open Developer Tool → Accessibility Inspector**. Select the booted simulator and Temryva in the target menu. In **Audits**, select **Clipped Text** and **Element Description** when available and record the selected checks. Run the audit at each viewport below. Expand the issue and use point inspection or the hierarchy to inspect the reported node and its parent. Record unavailable fields as unavailable. Save each HTML report with **File → Save Audit Report As…**. [Apple Accessibility Inspector](https://developer.apple.com/documentation/accessibility/accessibility-inspector) · [Apple audit and export instructions](https://developer.apple.com/documentation/accessibility/performing-accessibility-audits-for-your-app)

| Checkpoint | Reproduction and viewport |
|---|---|
| `approved-workload` | With the approved plan saved and no active preview, scroll slowly until **Manage tasks and availability** is fully visible. Match the Workload reference PNG with one course and one pending task. |
| `active-preview` | With the same saved workload, tap **Generate 14-day preview** again. Scroll to **Preview Actions** until **Discard preview** is fully visible and **Approve this plan** is above it. Keep the preview unsaved. Match the active-preview reference PNG. |
| `empty-stale-workload` | Close and relaunch the app to clear the unsaved preview. At standard text size, open Manage, delete **New assignment** before **New course**, and save. Keep the prior approval and leave availability and commitments empty. Restore largest text size and reopen Planner. Confirm the stale-plan message and zero courses and pending tasks. Scroll until the entire Manage button is visible and match the empty-stale Workload reference PNG. |

Match the automated viewport where possible. The diagnostic centers the target inside the window inset 100 pt from top and bottom. Scroll in short increments to align nearby headings and note which content crosses the navigation or tab bar. Capture the original viewport before selecting a finding, since inspection may move the scroll position.

## Collect and classify evidence

- Save `<checkpoint>-original.png`, `<checkpoint>-original.html` and the Inspector details or hierarchy screenshot. Include an explicit result for checkpoints where no issue reproduces.
- Keep the app state, text size and appearance fixed. Scroll just enough to put the reported element and its containing row fully within the usable scroll viewport, if they fit. Save `<checkpoint>-centered.png` and `<checkpoint>-centered.html` after re-auditing. Record the new bounds and scroll landmarks. If either frame cannot fit, capture overlapping positions and record which portions became visible.
- **Intrinsic clipping** is supported when glyphs or lines remain cut within the element or its containing row after the relevant bounds are fully visible. **Viewport cropping** is supported when the cut aligns with a scroll edge or bar and the same content appears intact after scrolling into view. Record audit and visual results separately. A disappearing warning alone does not establish the cause.
- Record **unresolved** when the issue cannot be tied to a node or the comparison cannot distinguish the causes. Preserve the audit export, candidate hierarchy and both viewports even when the Inspector gives no associated element.
- Return the three records below, all original and comparison captures, Inspector details, exported reports and the largest-text Settings screenshot. Keep the evidence outside Git and use fictional data only.

### Evidence record

Copy once per checkpoint and add one entry per finding when a checkpoint has multiple issues.

```text
Checkpoint:
Application commit:
Xcode version/build:
Simulator model, runtime/build and orientation:
Appearance and Dynamic Type category:
Fixture deadline and planner time zone:
Audit options and exact issue text (or no issue reproduced):
Element role, identifier, accessibility label and value:
Element bounds and parent role/bounds (x, y, width, height in pt):
Usable scroll viewport bounds and coordinate space:
Original scroll position and visible landmarks:
Original screenshot, Inspector hierarchy and audit HTML:
Centered scroll position, element/parent bounds and visible landmarks:
Centered screenshot, Inspector hierarchy and audit HTML:
Classification and supporting observations:
Confirmed root cause (or unresolved):
Smallest proposed corrective action, if supported:
```

The resulting evidence determines whether a targeted correction is justified. Check push authorization under [AGENTS.md](../../AGENTS.md) before any publication.
