---
name: ios-testing
description: Use for XCTest, XCUITest, regression fixtures and evidence review.
---

# ios-testing

## Activation and responsibility

Use for XCTest, XCUITest, regression fixtures and evidence review.

## Required context and repository paths

Read the scoped requirement and task. Inspect Tests/, AppTests/, PreviewUITests.swift, scripts/ios/test.sh.

## Engineering workflow

Choose the narrowest layer that reproduces the defect. Isolate fictional fixtures and wait on visible UI state. Read result bundles and correlate counts with the intended test methods.

## Validation checklist

- Check expected tests executed, assertions stayed intact and artifacts match the SHA.

## Anti-patterns

Using screenshots as proof of saved behavior or relying on arbitrary sleeps for navigation.

## Definition of done

Provide reproducible steps, explicit counts and platform limitations.
