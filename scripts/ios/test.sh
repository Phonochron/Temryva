#!/bin/bash
set -euo pipefail
target=$1
xcodebuild test -project Temryva.xcodeproj -scheme Temryva \
  -destination "platform=iOS Simulator,id=$UDID" -parallel-testing-enabled NO \
  -derivedDataPath "$RUNNER_TEMP/temryva-derived-data" \
  -only-testing:"${2:-$target}" -resultBundlePath "results/$target.xcresult" \
  ARCHS=arm64 ONLY_ACTIVE_ARCH=YES PREVIEW_CAPTURE=YES 2>&1 | tee "results/$target.log"
