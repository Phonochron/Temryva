---
name: ios-cloud-preview
description: Use for Temryva Actions builds, simulator launch, packaging and artifact diagnosis.
---

# ios-cloud-preview

## Activation and responsibility

Use for Temryva Actions builds, simulator launch, packaging and artifact diagnosis.

## Required context and repository paths

Read the scoped requirement and task. Inspect .github/workflows/ios-preview.yml, scripts/ios/, docs/ios-preview-guide.md.

## Engineering workflow

Check run SHA and first failed step. Match app and XCTest architecture, discover installed simulator metadata and retain diagnostics. Verify ARM64 simulator metadata, ZIP integrity and all four artifacts.

## Validation checklist

- Compare manifest with PNGs and confirm Appetize separately using the inner ZIP.

## Anti-patterns

Treating an uploaded artifact as a launch pass or uploading externally without authorization.

## Definition of done

Build, launch, tests and downloads are backed by a run URL and logs.
