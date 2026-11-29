#!/usr/bin/env bash
# Run by android-emulator.yml inside the booted emulator session.
set -uo pipefail
out=emu-out
pkg=org.ytmrs.android
mkdir -p "$out"
adb wait-for-device
sleep 40
adb shell input keyevent 82 || true
adb shell am broadcast -a android.intent.action.CLOSE_SYSTEM_DIALOGS || true
adb exec-out screencap -p > "$out/0-before-launch.png"
apk="$(ls apk/*.apk | grep -v test | head -1)"
adb install -r "$apk" 2>&1 | tee "$out/install.txt"
adb shell dumpsys package "$pkg" | grep -E 'versionName|versionCode|primaryCpuAbi' | tee "$out/package.txt"
adb logcat -c
adb shell monkey -p "$pkg" -c android.intent.category.LAUNCHER 1 2>&1 | tee "$out/monkey.txt"
sleep 15
adb exec-out screencap -p > "$out/1-after-15s.png"
sleep 25
adb exec-out screencap -p > "$out/2-after-40s.png"
pid="$(adb shell pidof "$pkg" | tr -d '\r')"
echo "pid after 40s: ${pid:-<not running>}" | tee "$out/process.txt"
adb shell dumpsys activity activities | grep -E 'mResumedActivity|topResumedActivity' | tee -a "$out/process.txt"
adb logcat -d > "$out/logcat.txt"
adb logcat -d -b crash > "$out/logcat-crash.txt" || true
echo "--- crash markers ---"
grep -nE 'FATAL EXCEPTION|Fatal signal|SIGSEGV|SIGABRT|backtrace:|panicked|ANR in' "$out/logcat.txt" | head -50 | tee "$out/crash-markers.txt"
echo "--- app log tail ---"
grep -iE 'ytm|RustStdout|NativeActivity' "$out/logcat.txt" | tail -60
exit 0
