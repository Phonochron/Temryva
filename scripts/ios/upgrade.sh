#!/bin/bash
set -euo pipefail

baseline=5a92886b2a7e0e27dd44f2644cbd322d4a8555d7
bundle=com.example.AdaptiveStudyPlanner
root=$PWD
scratch=$(mktemp -d "$RUNNER_TEMP/temryva-upgrade.XXXXXX")
upgrade_device=
cleanup() {
  if [[ -n "$upgrade_device" ]]; then
    xcrun simctl shutdown "$upgrade_device" || true
    xcrun simctl delete "$upgrade_device" || true
  fi
}
trap cleanup EXIT

read -r device_type runtime < <(python3 - "$UDID" <<'PY'
import json
import sys
with open("build-logs/inventory.json") as source:
    inventory = json.load(source)
for runtime, devices in inventory["devices"].items():
    for device in devices:
        if device["udid"] == sys.argv[1]:
            print(device["deviceTypeIdentifier"], runtime)
            sys.exit()
sys.exit("Preview simulator was not found in the inventory")
PY
)
upgrade_device=$(xcrun simctl create "Temryva Upgrade ${GITHUB_RUN_ID}" "$device_type" "$runtime")
echo "Baseline $baseline, successor $GITHUB_SHA, disposable simulator $upgrade_device ($runtime)"
xcrun simctl bootstatus "$upgrade_device" -b

git worktree add --detach "$scratch/before" "$baseline"
git worktree add --detach "$scratch/after" "$GITHUB_SHA"

run_probe() {
  local checkout=$1 scheme=$2 target=$3 method=$4
  printf '\n' >> "$checkout/AppTests/PersistenceTests.swift"
  cat "$root/scripts/ios/UpgradeProbe.swift" >> "$checkout/AppTests/PersistenceTests.swift"
  xcodebuild test -project "$checkout/$scheme.xcodeproj" -scheme "$scheme" \
    -destination "platform=iOS Simulator,id=$upgrade_device" -parallel-testing-enabled NO \
    -derivedDataPath "$scratch/$scheme-build" \
    -only-testing:"$target/PersistenceTests/$method" \
    -resultBundlePath "$root/results/$method.xcresult" \
    ARCHS=arm64 ONLY_ACTIVE_ARCH=YES | tee "$root/results/$method.log"
  grep -E "Test Case .*PersistenceTests.*$method.* passed" "$root/results/$method.log"
}

run_probe "$scratch/before" AdaptiveStudyPlanner AdaptiveStudyPlannerTests testSeedUpgradeFixture
container=$(xcrun simctl get_app_container "$upgrade_device" "$bundle" data)
echo "Baseline data container: $container"
cp "$container/Documents/upgrade-before.json" results/
# XCTest may have already terminated its host. Launch explicitly to verify both installs.
xcrun simctl launch --terminate-running-process "$upgrade_device" "$bundle"
xcrun simctl terminate "$upgrade_device" "$bundle"

xcrun simctl install "$upgrade_device" "$APP"
installed=$(xcrun simctl get_app_container "$upgrade_device" "$bundle" app)
test "$(plutil -extract CFBundleShortVersionString raw "$installed/Info.plist")" = 0.2.0
upgraded_container=$(xcrun simctl get_app_container "$upgrade_device" "$bundle" data)
echo "Upgraded data container: $upgraded_container"
# CoreSimulator can move the sandbox during install. Check a file from the
# original container before the new version has had a chance to run.
cmp results/upgrade-before.json "$upgraded_container/Documents/upgrade-before.json"
echo "The original snapshot is accessible after installation."
xcrun simctl launch "$upgrade_device" "$bundle"
xcrun simctl terminate "$upgrade_device" "$bundle"

run_probe "$scratch/after" Temryva TemryvaTests testVerifyUpgradeFixture
verified_container=$(xcrun simctl get_app_container "$upgrade_device" "$bundle" data)
cp "$verified_container/Documents/upgrade-after.json" results/
cmp results/upgrade-before.json results/upgrade-after.json
echo "Persisted planner and approved schedule match across the in-place upgrade."
