# Temryva constitution

| ID | Principle | Mandatory rule |
|---|---|---|
| C01 | Native iOS first | Preserve SwiftUI, SwiftData and SwiftPM unless an architectural change is justified and approved. |
| C02 | Offline first | The MVP works without mandatory accounts, network access, APIs or backend services. |
| C03 | Deterministic scheduling | Identical inputs and explicit planning context yield equivalent results. |
| C04 | Scheduling integrity | Check availability, commitments, deadlines, session bounds and workload accounting. |
| C05 | Honest feasibility | Preserve Fully Scheduled, Over Capacity, Needs Adjustment and Invalid Input. Over Capacity needs a valid capacity bound. Avoid global optimality claims. |
| C06 | Explicit control | Generate previews. Approval persists explicitly. Discard leaves saved state intact. Scenario Apply checks revision and commits atomically. |
| C07 | Persistence safety | Preserve versioned storage and upgrade compatibility. Expose unsupported or corrupt data errors and preserve the store. |
| C08 | Separation | Keep scheduling and scenario rules in Foundation-based StudyPlannerCore, presentation in SwiftUI and writes in PlannerStore. |
| C09 | Testability | Reproduce confirmed defects and add regression coverage where practical. Keep assertions and tests intact. |
| C10 | Accessible native UX | Provide clear navigation, usable labels, readable Light and Dark appearances and Dynamic Type support. |
| C11 | Minimal dependencies | Require a demonstrated need and justified maintenance cost for dependencies. |
| C12 | Reproducibility | Preserve the Windows to GitHub Actions to iOS Simulator workflow. |
| C13 | Evidence | Label implementation, static checks, simulator results, physical-device results and manual confirmation separately. |
| C14 | Controlled changes | Follow AGENTS.md, approved phase scope and migration, publication and destructive-action approvals. |

Record a proposed amendment and its impact in the spec and plan before requesting approval.
