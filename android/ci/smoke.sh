#!/usr/bin/env bash
# usage: smoke.sh APK OUTPUT_DIR. Installs the app on the running emulator, starts it and takes screenshots.
# The link check is switched off for blocwerk.app: this build has a debug key, which the site does not name.
set -euo pipefail
apk=$1 out=$2
package=me.zannagh.blocwerk
mkdir -p "$out"

adb install "$apk"
flags='--disable-fre --no-first-run --no-default-browser-check'
flags+=' --disable-digital-asset-link-verification-for-url=https://blocwerk.app'
adb shell "echo '_ $flags' > /data/local/tmp/chrome-command-line"
adb shell am set-debug-app --persistent com.android.chrome
adb shell pm list packages com.android.chrome | tee "$out/browser.txt"

adb logcat -c
adb shell am start -W -n "$package/com.google.androidbrowserhelper.trusted.LauncherActivity"
sleep 1
adb exec-out screencap -p > "$out/1-splash.png"
sleep 30
adb exec-out screencap -p > "$out/2-site.png"

adb shell dumpsys activity activities | grep -E 'ResumedActivity' | tee "$out/activity.txt"
adb logcat -d > "$out/logcat.txt"
if grep -A3 'FATAL EXCEPTION' "$out/logcat.txt" | grep -q "Process: $package"; then
  adb logcat -d -b crash
  echo "::error::The app crashed."
  exit 1
fi
# The launcher hands over to the browser; the home screen in front means nothing opened.
grep -q -e com.android.chrome -e "$package" "$out/activity.txt"
