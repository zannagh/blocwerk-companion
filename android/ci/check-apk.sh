#!/usr/bin/env bash
# usage: check-apk.sh APK VERSION BUILD. The built app has this version and asks for nothing new.
set -euo pipefail
apk=$1 version=$2 build=$3

tools=$(find "$ANDROID_HOME/build-tools" -mindepth 1 -maxdepth 1 | sort -V | tail -1)
badging=$("$tools/aapt2" dump badging "$apk")
IFS=. read -r major minor patch <<< "$version"
code=$((major * 1000000 + minor * 10000 + patch * 100 + build))
grep -F "package: name='me.zannagh.blocwerk' versionCode='$code' versionName='$version'" <<< "$badging"

# androidx.core adds a permission of the app's own, which grants nothing.
permissions=$("$tools/aapt2" dump permissions "$apk" | sed -n "s/^uses-permission: name='\([^']*\)'.*/\1/p")
echo "$permissions"
extra=$(grep -vx -e android.permission.POST_NOTIFICATIONS -e android.permission.INTERNET \
  -e me.zannagh.blocwerk.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION <<< "$permissions" || true)
if [ -n "$extra" ]; then
  echo "::error::The app asks for more than it should: $extra"
  exit 1
fi
