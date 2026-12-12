# Temryva repository instructions

Read constitution.md, spec.md, plan.md and tasks.md before scoped implementation. Find the requirement and task IDs, confirm the approved phase, and use only the relevant skill under .agents/skills. Read the skill file directly if the agent does not expose workspace discovery.

Inspect relevant code, tooling and existing tests. Preserve unrelated changes. Use the smallest coherent implementation and keep SwiftUI, StudyPlannerCore and SwiftData responsibilities separate. Write project material and commits in English.

Use the package tests for domain changes and the native CI suite for affected app, persistence or build behavior. Reproduce confirmed regressions, retain assertions and document validated outcomes, run SHAs and remaining gaps. Check links, identifiers and diffs for documentation changes. Update specs and evidence when the approved behavior changes.

Never expose credentials or reset real user data. Obtain user confirmation before pushing, deploying, publishing, or performing destructive or irreversible operations. Respect explicit phase limits and preserve historical verification records.
