# Temryva visual baseline audit

Reviewed all 13 semantic targets and 14 PNGs from [Phase 6.1](https://github.com/Phonochron/Temryva/actions/runs/49093111559/artifacts/16667829001). The run built commit 600f9ad44633cdc793c4193f25d3fe4151c25b09 on iPhone 16 Pro, iOS 18.6, at 1206 x 2622. Light Mode covers all targets. Dark Mode covers the empty planner only.

| Target | Observed | Proposed response |
|---|---|---|
| SC-01 Planner, Light and Dark | Workload and generation use similar visual weight. Guidance follows the action. | Move first-use guidance next to its action. Give the product header a recognizable paper and contour treatment. |
| SC-02 Edit inputs | Four sections are identifiable. Empty sections give little context about sequence. | Keep native Form and make course-to-task dependency clear near Add task. |
| SC-03 Course | Disclosure and color picker are familiar. Short collapsed labels give little context. | Keep the disclosure, show the course name and use color as a redundant cue. |
| SC-04 Task | Expanded details consume much of the first viewport. Deadline and durations carry similar weight. | Show deadline, remaining time and priority in the collapsed summary. Keep fields in the expanded editor. |
| SC-05 Availability | Day and time are visible after expansion. Stepper values occupy separate rows. | Put the selected weekday and time span in the collapsed label, retain the native controls. |
| SC-06 Empty feasibility | Copy correctly says No tasks to schedule, followed by several zero metrics with equal visual weight. | Lead with the empty message. Keep metrics available as supporting detail. |
| SC-07 What-if entry | The entry is compact and the create action is a normal row. | One clear Create scenario action with concise draft guidance. |
| SC-08 Settings | All sections fit. Time zone value is less prominent than the title. | Preserve the native picker and make the current zone easier to scan. |
| SC-09 Saved workload | Course and pending task counts are legible. No approved schedule is signaled by generic first-plan copy. | Show saved workload and an explicit No approved plan state. |
| SC-10 What-if comparison | Inline arrows are readable but baseline, proposed and difference are not distinct fields. | Align three roles with actual signed differences. Stack at accessibility sizes. |
| SC-11 Over Capacity preview | Warning and capacity proof are present but separated by a long metric list. | Lead with the proof summary and show scheduled and unscheduled minutes next. |
| SC-12 Approved overload | Captured report closely resembles the preview. Approval state is inferred from missing controls. | Show a text label for Approved plan and the plan date. Keep feasibility distinct from persistence state. |
| SC-13 Feasible preview | First visible report rows show 30 minutes scheduled. Upcoming sessions require scrolling. | Surface the next dated session after the summary and provide the full grouped timeline below. |

The dominant neutral form background and default blue action styling are observable. Preferring warm paper and evergreen is a design decision. Screenshot contrast, reading order, tap targets, Dynamic Type and motion comfort need separate native validation. The baseline offers no usability-study evidence.
