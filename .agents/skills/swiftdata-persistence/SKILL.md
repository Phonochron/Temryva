---
name: swiftdata-persistence
description: Use for SwiftData schema, upgrade, save failures and revision consistency.
---

# swiftdata-persistence

## Activation and responsibility

Use for SwiftData schema, upgrade, save failures and revision consistency.

## Required context and repository paths

Read the scoped requirement and task. Inspect App/PlannerStore.swift, AppTests/PersistenceTests.swift, scripts/ios/upgrade.sh, scripts/ios/UpgradeProbe.swift.

## Engineering workflow

Trace schema version and payload decoding. Verify revision checks before commit and retained state after an error. Use a disposable fixture store and compare both snapshots across an in-place install.

## Validation checklist

- Check hosted tests, container contents and snapshot equality. Allow sandbox paths to relocate.

## Anti-patterns

Resetting a store, assuming a stable container UUID or changing bundle identity as a fix.

## Definition of done

Open, save and upgrade outcomes are recorded for the affected versions.
