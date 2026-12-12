---
name: swift-engineering
description: Use for Swift 6 domain code, value types, Foundation and isolation review.
---

# swift-engineering

## Activation and responsibility

Use for Swift 6 domain code, value types, Foundation and isolation review.

## Required context and repository paths

Read the scoped requirement and task. Inspect Package.swift, Sources/StudyPlannerCore/, App/PlannerStore.swift.

## Engineering workflow

Keep models Codable and Sendable where required. Pass context explicitly and keep UI state on the main actor. Trace thrown errors to the existing presentation boundary.

## Validation checklist

- Compile the affected module and run relevant package or hosted tests.

## Anti-patterns

Global clocks in the domain, actor isolation escape hatches and unnecessary abstractions.

## Definition of done

Supported call sites compile and domain behavior has regression evidence.
