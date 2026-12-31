# Temryva

Temryva is an offline iPhone study planner for iOS 17 and later. Enter coursework and available study time, then build a 14-day schedule that shows what fits and what still needs time.

**[Open the interactive design preview](docs/design/interface-preview.html)** | [Documentation](docs/README.md) | [Run the iOS simulator build](docs/guides/ios-simulator-preview.md)

| Screen | What you can do |
| --- | --- |
| **Today** | See upcoming sessions, log study time, and open Study History for dated entries and your weekly total. |
| **Plan** | Preview, approve, or discard a 14-day schedule. Use Plan Lab to compare changes before applying them. |
| **Workload** | Add tasks and courses. Set weekly availability and fixed commitments. |

## Try the app

```mermaid
flowchart LR
  W["Workload<br/>Add tasks and study time"] --> P["Plan<br/>Review the preview"]
  P -->|Approve| T["Today<br/>See the next session"]
  P -->|"Try a change"| S["Plan Lab<br/>Compare a draft"]
  S -->|Apply| T
  S -->|Discard| P
```

- **Mac:** Open `Temryva.xcodeproj` in Xcode 16 or later. Select the **Temryva** scheme and an iPhone simulator, then press **Command-R**.
- **Windows:** Open the interactive preview in a browser. For the native app, use an iOS simulator build with Appetize. [Simulator and Appetize guide](docs/guides/ios-simulator-preview.md)
- **Try a sample:** Add one course, a task with a deadline, and a study window before it. Generate and approve a preview, then check Today.

The design preview uses fictional data. The native app uses SwiftUI and saves approved plans locally with SwiftData.

## Develop and test

| Path | Responsibility |
| --- | --- |
| `App/` | SwiftUI screens and SwiftData persistence |
| `Sources/StudyPlannerCore/` | Scheduling, data models, and scenario rules |
| `Tests/`, `AppTests/`, `UITests/` | Domain, persistence, and UI tests |
| `Config/` | App and integration test build settings |
| `scripts/ios/` | Simulator capture, XCTest execution, and store upgrades |

Run `swift test` for the scheduling package. Run native checks using the shared Xcode scheme or the [iOS preview workflow](docs/guides/ios-simulator-preview.md). The revised interface still needs a fresh native simulator run. [Verification history](docs/verification/README.md)
