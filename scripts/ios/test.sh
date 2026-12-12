#!/bin/bash
set -euo pipefail
target=$1
xcodebuild test -project AdaptiveStudyPlanner.xcodeproj -scheme AdaptiveStudyPlanner \
  -destination "platform=iOS Simulator,id=$UDID" -parallel-testing-enabled NO \
  -derivedDataPath "$RUNNER_TEMP/aerunvi-derived-data" \
  -only-testing:"$target" -resultBundlePath "results/$target.xcresult" \
  ARCHS=arm64 ONLY_ACTIVE_ARCH=YES PREVIEW_CAPTURE=YES 2>&1 | tee "results/$target.log"
