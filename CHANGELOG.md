# Changelog

## Phase 7.2 verification

- Add focused largest-text Planner diagnostics alongside the comprehensive regression audit.
- Expose What-if column labels and exact signed values to accessibility and test positive and negative workload differences.
- Wait for simulator recording readiness before the motion exercise and capture the appearance variants outside the normal-motion clip.

## Unreleased

- Redesign the interface around Today, Plan, and Workload. The native build of this version is awaiting simulator verification. [Current interface design](docs/design/interface-design.md)
- Preserve the previous Field Notes design and its 19 simulator captures in the [design and accessibility report](docs/verification/field-notes-design-and-accessibility.md).

- Validate preview revision, time zone and planning day at approval. Show explicit empty workload copy.
- Extend core, persistence and populated UI regression coverage. Phase 6.1 verified 27 tests and probes in native CI.
- Retain 0.2.0 as the verified engineering preview. A separately approved milestone can advance to 0.3.0 with its own versioned build and upgrade evidence.

- Add the constitution, specification, technical plan, task backlog and project-specific agent skills.

## 0.2.0 (simulator preview)

- Introduce the Temryva display name and planner title.
- Rename the native project, scheme, application and test targets.
- Package the simulator build as Temryva.zip in the Temryva-iOS-Simulator artifact.
- Include the approved provisional calendar-progress app icon. Final visual identity will be reviewed in Phase 7.
- Rename the existing repository to Phonochron/Temryva while preserving its history and application bundle identifier.

- Verify the in-place upgrade from 0.1.0 with matching SwiftData snapshots. [Phase 4.1 run](https://github.com/Phonochron/Temryva/actions/runs/48966672121)

## 0.1.0

- Offline study planning, deterministic scheduling and what-if analysis.
- Verified ARM64 simulator build, persistence tests and nine native screenshots in [Phase 3](docs/verification/simulator-smoke-test.md).
