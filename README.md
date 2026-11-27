# blocwerk-companion

An iOS companion app for the Blocwerk web app. Used for health data upload and easier wall updates.

## Status

First scaffold:

- Onboarding and settings for the Blocwerk instance address. **Sign-in is not built yet.**
- The web app's look: its colours, type and phone layout (see *Styling*).
- LiDAR capture prototype: live mesh overlay, 4K video with per-frame data, share or Files export.
- No upload to an instance yet, and no HealthKit.

## Styling

`BlocwerkCompanion/Theme` holds the web app's design tokens (colours for light and dark, type,
spacing, radii, shadows) and the shared buttons and components. The bottom bar is the web app's phone
bar: Walls, Activity, Tools and Profile (`AppTab`). `AppTab+Screen.swift` is the page registry: a
page is a native view or `WebPagePlaceholder`, which opens the same page of the instance in the
browser. Wall scan is a tool (Tools > Wall scan, with Saved scans); settings live under Profile.
The fonts Bricolage Grotesque and Manrope are bundled under the SIL Open Font License 1.1, with
their licences in `Theme/Fonts` and under *Settings > Acknowledgements*.
The app icon (with its dark and tinted variants) and the logo on the first screen are the web app's
mark, redrawn at 1024 pixels by `swift scripts/make-icon.swift`. In debug builds the launch
arguments in `DebugLaunch` open a tab, tool or settings directly.

## Requirements

- Xcode 27.2 or later. No third-party dependencies; the Xcode project is checked in.
- iOS 26, iPhone only. Capture needs a LiDAR iPhone (Pro models). On other devices and in the
  simulator Wall scan says so; the rest of the app works.

New Swift files are picked up from the folders automatically; the project file needs no edit.

## Build and test

```sh
scripts/build.sh              # unsigned compile check for simulator and device
scripts/test.sh               # unit tests on a simulator (SIMULATOR="iPhone 17" picks another)
```

The tests cover depth sampling, the frame queue, the space and length limits, the manifest, depth
encoding, the video and package writer with its failure cases and the address handling.
AR sessions do not run in the simulator, so the ARKit and camera code is only checked on a device.

## Run on a device

1. Open `BlocwerkCompanion.xcodeproj` in Xcode, signed in with an account of team `5MAFJY995R`.
2. Connect a LiDAR iPhone with Developer Mode on, select it and press Run. Signing is automatic
   (`Signing.xcconfig`); the first run registers the device with the team.

## Capture packages (prototype format)

A capture is one continuous **4K video** (ARKit's 4K video format, HEVC, about 30 Mbit/s, so
roughly 225 MB per minute) plus data for every frame. There are no stills and the app picks no
keyframes; that is the server's job. When recording starts, exposure (with ISO), white balance and
focus are locked, so aim at the wall first. ARKit's autofocus is off while recording so that it does
not undo the focus lock. Both are released when recording stops. Every line of `frames.jsonl` has the
camera's lens position, ISO, exposure duration and white-balance gains, which shows whether the lock
held (not yet checked on a device).

Recording needs 3 GB of free space to start. It stops by itself below 500 MB free or after
10 minutes; the capture screen shows the time and space left.

Each recording is a folder in the app's Documents, visible in the Files app under
*On My iPhone > Blocwerk > Scans*. It can also be shared as a zip from the capture screen or from
the *Scans* tab.

```
Scans/<scanId>/
  manifest.json            schemaVersion 0, schema "blocwerk-scan/0-prototype"
  video/seg0-000.mov       4K HEVC, native sensor orientation
  frames.jsonl             one line per video frame: pose, intrinsics, times, exposure, tracking
  depth/f000000.png        raw scene depth, 16-bit millimetres, 0 = no value (5 per second)
  confidence/f000000.png   depth confidence, 8-bit, 0 low to 2 high
```

**`schemaVersion` 0 is a prototype and may change without migration.** Field names follow the
planned `blocwerk-scan/1` package. Not recorded yet: a wall box and the ARKit mesh (the mesh is
shown on screen only). The planned binary pose stream and 60 s video pieces are replaced here by
`frames.jsonl` and a single video file, and the zip is an ordinary one, not `.bwscan`.

The manifest has a `conventions` object, the camera lock values, frame counts, one segment and,
once the recording is closed (`complete: true`), a `files` list with sizes and SHA-256 hashes.
Each line of `frames.jsonl` that has depth names its files and their size. How depth pixels map
onto the 16:9 video frame still has to be verified with a recording from a device.

At a serious (or critical) thermal state recording stops, and it cannot start again until the iPhone
has cooled down. Leaving the capture tab or the app also ends a recording.

If writing fails, or iOS gives too little background time to close a recording, what was written is
kept and the manifest says `complete: false`, with the reason in `error` where it could be saved.

## Release (TestFlight)

Everything runs locally with `xcodebuild`; there is no fastlane or CI.

Prerequisites (the first two exist for this team):

1. An app record (name Blocwerk) in App Store Connect for the bundle id `me.zannagh.blocwerk.ios`.
2. The App Store provisioning profile for that bundle id with the team's Apple Distribution
   certificate, named `Blocwerk iOS App Store`, installed in
   `~/Library/Developer/Xcode/UserData/Provisioning Profiles`. For another name, set
   `ASC_PROFILE_NAME`.
3. The Apple Distribution certificate and its private key in the login keychain, with `codesign`
   allowed to use it.
4. An App Store Connect API key. Keep the `.p8` file outside the repository.

Each release:

```sh
scripts/archive.sh            # unsigned archive in build/

export ASC_KEY_ID=...         # key id
export ASC_ISSUER_ID=...      # issuer id
export ASC_KEY_PATH=...       # absolute path of the .p8 file
scripts/upload-testflight.sh  # signs manually (ExportOptions.plist) and uploads
```

The archive is made without a signing identity on purpose: the team's builds are signed manually
during the export. `archive.sh` ad-hoc signs the app so that it carries
`BlocwerkCompanion.entitlements` (only the increased memory limit; the profile allows more than
the app uses).
`ExportOptions.plist` sets `manageAppVersionAndBuildNumber`, so Xcode raises a build number that
App Store Connect already has. Set `MARKETING_VERSION` in `Signing.xcconfig` for a new version.

## License

See [LICENSE](LICENSE).
