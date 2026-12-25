#!/usr/bin/env bash
# Runs one case on the booted emulator and checks the logcat: "null-color" must crash, every other case must stay up
set -u -o pipefail

case="${1:?usage: run-android.sh <case>}"
package="com.example.shadowrepro"
log="results/android-$case.log"
mkdir -p results

apk=$(find bin/Release -name "$package-Signed.apk" | head -1)
[ -n "$apk" ] || { echo "No signed APK found."; exit 1; }
timeout 300 adb install -r "$apk" || { sleep 10; timeout 300 adb install -r "$apk"; } || exit 1

adb logcat -G 16M
{ echo "API $(adb shell getprop ro.build.version.sdk | tr -d '\r')"; adb shell getprop ro.build.fingerprint | tr -d '\r'; } | tee results/device.txt
adb logcat -c
# Streamed to the file, because a dump of the whole buffer was once cut off mid-line on a busy emulator
adb logcat -v threadtime > "$log" &
logcat=$!
trap 'kill "$logcat" 2> /dev/null' EXIT
adb shell am start -W -n "$package/.MainActivity" -e case "$case"

for _ in $(seq 1 60); do
    sleep 2
    if grep -aqE "E AndroidRuntime: +Process: $package," "$log" || grep -aq "SHADOWREPRO case=$case ALIVE" "$log"; then break; fi
done
sleep 5

echo "--- app lines"
grep -a "SHADOWREPRO" "$log"
grep -a "E AndroidRuntime" "$log" | head -30

if [ "$case" = "null-color" ]; then
    crash=$(grep -a "E AndroidRuntime" "$log")
    grep -q "Process: $package" <<< "$crash" &&
        grep -q "System.NullReferenceException" <<< "$crash" &&
        grep -q "at Microsoft.Maui.Platform.WrapperView.ShadowChanged" <<< "$crash" &&
        ! grep -aq "SHADOWREPRO case=$case ALIVE" "$log" ||
        { echo "NOT AS EXPECTED: expected a NullReferenceException in WrapperView.ShadowChanged"; exit 1; }
    echo "AS EXPECTED: the app crashed with NullReferenceException in WrapperView.ShadowChanged"
else
    grep -aq "SHADOWREPRO case=$case ALIVE" "$log" &&
        ! grep -aqE "E AndroidRuntime: +Process: $package," "$log" &&
        [ -n "$(adb shell pidof "$package")" ] ||
        { echo "NOT AS EXPECTED: expected the app to stay up"; exit 1; }
    echo "AS EXPECTED: the app is running"
fi
