# Blocwerk for Android

blocwerk.app in a Trusted Web Activity: the site full screen with its own icon, splash screen, notifications and links.
There is no code of our own, only a manifest and resources around
[android-browser-helper](https://github.com/GoogleChrome/android-browser-helper). A browser that cannot run a Trusted
Web Activity opens the site in a Custom Tab, with a small bar on top.

## Build

JDK 21 and the Android SDK (`ANDROID_HOME`, platform 36), then in `android/`:

```bash
./gradlew lintDebug assembleDebug
```

The APK is in `app/build/outputs/apk/debug/`. CI (`.github/workflows/android.yml`) builds it, starts it in an emulator
and keeps the APK and two screenshots. A debug build is not named by the website, so on a phone it shows the bar.

## Versions

`versionName` is the iPhone app's version, by default from `scripts/version.sh` (pass `-PappVersion=x.y.z` for another).
`versionCode` is `major * 1000000 + minor * 10000 + patch * 100 + build`; `-PbuildNumber` is 1 to 99 (default 1).

## Release

Run the workflow **Android release** by hand with the version that is out and a build number. It attaches the signed APK
(to download) and the AAB (for the Play Store) to the GitHub release `android-v<version>-<build>`.

It needs these repository secrets:

| Secret | Content |
|---|---|
| `ANDROID_KEYSTORE_BASE64` | the keystore file, base64 |
| `ANDROID_KEYSTORE_PASSWORD` | its password |
| `ANDROID_KEY_ALIAS` | the key's name in it |
| `ANDROID_KEY_PASSWORD` | the key's password |

Without `ANDROID_KEYSTORE_BASE64` it releases nothing and only keeps a debug-signed APK as a workflow artifact.

**Keep the keystore and its passwords safe outside GitHub.** Android installs an update only if it is signed with the
same key, and secrets cannot be read back.

## What the website needs

The app starts at `https://blocwerk.app/open` (the walls list, or for a guest what can be browsed). That address
exists from the first website release after 1.37.0: **deploy that before an APK is released**, or the app opens on
"page not found".

`https://blocwerk.app/.well-known/assetlinks.json` must name the package `me.zannagh.blocwerk` and the SHA-256
fingerprint of the signing key:

```bash
keytool -list -v -keystore release.keystore -alias <name> | grep SHA256
```

The release job prints it too. Set it on the website (see the website's `docs/runbooks/android-app.md`). The Play Store
signs with a key of its own: add that fingerprint beside the first one. Without a match the app works, but shows the
browser's bar, and links to blocwerk.app do not open in it by themselves.
