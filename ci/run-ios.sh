#!/usr/bin/env bash
# Runs every case on a new simulator and checks that the app stays up
set -u -o pipefail

bundle="com.example.shadowrepro"
mkdir -p results
app=$(find bin/Release/net11.0-ios/iossimulator-arm64 -maxdepth 1 -name "*.app" | head -1)
[ -n "$app" ] || { echo "No app found."; exit 1; }

runtime="com.apple.CoreSimulator.SimRuntime.iOS-27-2"
device=$(xcrun simctl create shadow-repro com.apple.CoreSimulator.SimDeviceType.iPhone-17-Pro "$runtime") || exit 1
trap 'xcrun simctl delete "$device"' EXIT
xcrun simctl bootstatus "$device" -b
xcrun simctl install "$device" "$app" || exit 1

failed=0
for case in null-color color null-brush workaround stroke-null-color stroke-color; do
    log="results/ios-$case.log"
    SIMCTL_CHILD_REPRO_CASE="$case" xcrun simctl launch --console --terminate-running-process "$device" "$bundle" > "$log" 2>&1 &
    launch=$!
    for _ in $(seq 1 60); do
        sleep 2
        grep -aq "SHADOWREPRO case=$case ALIVE" "$log" && break
        kill -0 "$launch" 2> /dev/null || break
    done

    echo "--- $case"
    grep -a "SHADOWREPRO\|Exception\|   at " "$log" | head -30
    if grep -aq "SHADOWREPRO case=$case ALIVE" "$log" && kill -0 "$launch" 2> /dev/null; then
        echo "RESULT ios case=$case running" | tee -a results/ios-results.txt
    else
        echo "RESULT ios case=$case stopped" | tee -a results/ios-results.txt
        failed=1
    fi
    xcrun simctl terminate "$device" "$bundle" > /dev/null 2>&1
    wait "$launch"
done

exit "$failed"
