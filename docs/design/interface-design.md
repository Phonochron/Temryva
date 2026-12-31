# Temryva planner redesign

[Open the interactive concept](interface-preview.html). The sample data stays in the browser session. The prototype illustrates navigation, quick capture, plan comparison, and visual states.

## References

| Reference | Decision for Temryva |
| --- | --- |
| [Flighty, Apple Design Award for Interaction](https://developer.apple.com/design/awards/2023/#interaction) | Give one time-sensitive item the first screen. Identify the study task before its time range and keep forecast metrics below the agenda. |
| [Apple Calendar](https://support.apple.com/guide/iphone/change-how-you-view-events-iphfd1054569/ios) | Use dated, chronological rows for the sessions after the next one. The schedule is understandable without reading a dashboard of totals. |
| [Apple Landmarks sample](https://developer.apple.com/documentation/swiftui/landmarks-building-an-app-with-liquid-glass) | Use the system tab bar and navigation stack. Keep actions such as Add Task in the toolbar. |
| [Apple SwiftUI navigation sample](https://developer.apple.com/documentation/swiftui/bringing-robust-navigation-structure-to-your-swiftui-app) | Give Today, Plan, and Workload their own navigation stacks. Use sheets for focused tasks like quick entry. |
| [Things 3 Today and Upcoming](https://culturedcode.com/things/support/articles/4001304/) | Separate today's next action from planning and organizing. Put task entry in one sheet with a system form. |
| [Structured](https://structured.app/) | Use a chronological session list with prominent start times. Temryva gives capacity and workload risk equal weight. |
| [Apple typography](https://developer.apple.com/design/human-interface-guidelines/typography) | Use SF Pro for controls, rows, and labels. Use New York through SwiftUI's serif system design for titles and times. |
| [Apple Wallet passes](https://support.apple.com/en-gb/guide/iphone/iphe7aa3336/ios) | Give the most important item one focal surface. The Temryva card shows a study session and has its own typography and layout. |

## Information architecture

- **Today** shows the next scheduled session first, followed by two upcoming study blocks and plan coverage. The title, course, and actual start and end time lead the session card. Empty and stale schedules guide the user to the action that resolves them.
- **Plan** contains the schedule, feasibility explanation, and approval. Plan Lab starts here with the same planning instant as its baseline, and retains explicit Apply and Discard actions.
- **Workload** shows the three nearest incomplete deadlines above its editors. Quick Capture is a toolbar action on Today and Workload. It saves a complete task with its course, deadline, and estimate through existing validation. If there is no course yet, the action opens Courses first.
- **Study History** opens from the Today toolbar. A single weekly total leads a list of dated sessions. A native navigation push and system list carry the transition and scrolling. [Study History preview](interface-preview.html?screen=today&history=sample)
- **Settings** moves into a toolbar destination. The planning time zone and privacy information remain available.

The session uses a flat iOS grouped surface with system label colors and a separator. Copper is reserved for plan actions and progress. Feasibility states use their own symbols and text. The HTML uses browser font fallbacks and fictional data. Standard navigation can adopt the platform appearance on newer iOS when built with the latest SDK. [Apple Liquid Glass adoption](https://developer.apple.com/documentation/TechnologyOverviews/adopting-liquid-glass)

### Color comparison

Every comparison uses the same session, type hierarchy, and neutral card, so the accent is the only change. Switch appearance in each concept to see its light and dark variants.

| Concept | Light / dark accent | Reading on Today |
| --- | --- | --- |
| [Copper](interface-preview.html?screen=today) | `#8B452F` / `#E6AA92` | Selected. Warmer than the grayscale surfaces, with enough separation to guide the eye to the plan progress and action. The focused-control approach follows the [iPhone Clock timer](https://support.apple.com/en-mt/guide/iphone/iph8241d6b2a/ios). |
| [Slate blue](interface-preview.html?screen=today&palette=slate) | `#2D5872` / `#9CC8E3` | A cool utility accent. It reads naturally on a control, as with [Things 3’s blue Magic Plus](https://culturedcode.com/things/blog/page/2/). |
| [Dusty rose](interface-preview.html?screen=today&palette=rose) | `#854456` / `#E0AAB8` | A softer editorial option. In this layout it brings more visual attention to the progress bar than the session needs. |
| [Muted red](interface-preview.html?screen=today&palette=red) | `#A4313B` / `#FF9295` | Easy to spot. On the same screen as an unscheduled workload count, it can suggest a warning where the bar represents ordinary progress. [Apple HIG color](https://developer.apple.com/design/human-interface-guidelines/color/) |
| [Graphite](interface-preview.html?screen=today&palette=graphite) | `#424242` / `#D4D4D4` | The quietest option, with the least separation between navigation and ordinary content. A useful baseline for the time-first hierarchy inspired by [Flighty](https://developer.apple.com/news/?id=970ncww4). |

The native copper accent has light, dark, and increased-contrast variants. The browser alternatives are review aids.

## Motion and performance

- Use default system navigation and sheet motion. Start with a roughly 200–250 ms smooth spring for a capacity value or progress change. Animate the state change once and suppress custom movement under Reduce Motion. [Apple HIG motion](https://developer.apple.com/design/human-interface-guidelines/motion) · [SwiftUI spring animation](https://developer.apple.com/videos/play/wwdc2023/10156/)
- The previous Planner generated a report synchronously before publishing its preview. Plan Lab could generate the same proposal repeatedly while building a comparison. The redesign calculates from captured input off the main actor. Planner checks the request and revision before publishing. Plan Lab reuses the evaluated report for comparison and Apply, and a direct draft edit invalidates it.
- Preview speed and animation smoothness have separate checks. Use a Release build on a physical iPhone and profile taps, scrolls, tab switches and scenario edits with the SwiftUI and Hitches instruments. Compare the same 100-task fixture before and after. Test both appearances, VoiceOver, largest Dynamic Type, and Reduce Motion. The existing largest-text clipping gate remains open. [Apple SwiftUI performance guide](https://developer.apple.com/documentation/Xcode/understanding-and-improving-swiftui-performance)

The native redesign was approved with iOS 17 as the deployment minimum. The existing Field Notes design and Phase 7 evidence remain available for comparison. The redesigned build, accessibility audit, and physical-device motion measurements still need verification.
