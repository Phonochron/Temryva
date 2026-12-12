---
name: swiftui-engineering
description: Use for Temryva SwiftUI state, navigation, composition and previews.
---

# swiftui-engineering

## Activation and responsibility

Use for Temryva SwiftUI state, navigation, composition and previews.

## Required context and repository paths

Read the scoped requirement and task. Inspect App/StudyPlannerApp.swift, App/PlannerView.swift, App/InputEditor.swift, App/ScenarioView.swift.

## Engineering workflow

Retain local form copies and explicit Save or Cancel. Use the store for saved data and domain calls for preview. Use fictional state in previews. Preserve navigation and test selectors.

## Validation checklist

- Verify each affected route, cancellation and appearance on simulator when applicable.

## Anti-patterns

Writing to SwiftData from views or presenting a preview as an approved plan.

## Definition of done

Affected flows render and save only through explicit user actions.
