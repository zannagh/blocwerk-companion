# blocwerk-companion

An iOS companion app for the Blocwerk web app. Used for health data upload and easier wall updates.

## Status

First scaffold:

- Onboarding and settings for the Blocwerk instance address. **Sign-in is not built yet.**
- The web app's look: its colours, type and phone layout (see *Styling*).
- LiDAR capture: 4K video with per-frame data, depth and the ARKit mesh, exported as one `.bwscan` file.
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

## Capturing a wall

1. **Mark the wall.** Tap where the wall meets the floor at its left end, then at its right end,
   then tap the top edge. Adjust the height and how far the box reaches out (overhangs, volumes)
   with the sliders. The box limits the coverage and is the server's crop.
2. **Record.** The wall is covered in 10 cm patches: red not seen, orange seen once, yellow
   missing a frontal view or angles, green seen frontally, from two other directions and at least
   four times (patches facing down, like an overhang, also need a view from at least 20° below). Only views
   from 0.5 to 2 m and flatter than 65° count. The percentage is the green share of the area; the
   strip at the bottom shows the whole wall. Hints say when to step back, come closer, move more
   slowly, add light or aim up into the overhang.
3. **Pause / resume** closes the segment and starts a new one in the same package. Leaving the app,
   an interruption or a hot iPhone pause too. On return ARKit looks for the old origin for 20 s;
   if it is not found, the capture is saved as it is and a new one starts from marking the wall.
4. **Finish** (suggested from 90 % green, "finish anyway" below) saves the mesh and closes the
   package; the summary offers the `.bwscan` export.

## Mock scan (simulator and debug builds)

In the simulator the capture tab runs a **mock scan**: a synthetic home wall (4 m × 3 m, a 30°
overhang panel on the right, hold-like bumps, a mat floor) drawn by RealityKit without AR, and a
scripted camera path (about two minutes) sweeping it from the front, both sides, low and high and
up into the overhang. It drives the same capture screen, coverage helper and recorder as a real
capture. Taps on the wall mark the wall box like taps on the camera view.

It writes a real package with `synthetic: true`: 1280×720 HEVC video drawn by a small software
renderer from the virtual camera (plywood with a T-nut grid), depth and confidence from the
geometry (exact, all high confidence), exact poses and intrinsics, and the geometry as the mesh.
Use it to test the server upload. In debug builds on a LiDAR iPhone the capture tab has a
*Mock scan* button; in release builds it appears once *Settings > Developer > Mock scan* is on.

Launch arguments script it, for example for screenshots:

```sh
xcrun simctl launch <device> me.zannagh.blocwerk.ios -instanceURL https://blocwerk.example \
  -mockAutoWallBox YES -mockAutoRecord YES -mockHoldAt 0.6 -mockSpeed 4
```

`-mockAutoWallBox` places the box, `-mockAutoRecord` starts recording, `-mockHoldAt 0.6` stops
feeding frames at 60 % green, `-mockAutoFinish` finishes at the end of the path,
`-mockOpenExport` opens the export sheet on the summary, `-mockSpeed` runs the path faster
(a Release build keeps up best).

## Capture packages (`blocwerk-scan/1`)

A capture is **4K video** (ARKit's 4K video format, HEVC, about 30 Mbit/s, so roughly 225 MB per
minute) plus the pose and intrinsics of every frame, depth five times a second and the ARKit mesh.
There are no stills and the app picks no keyframes; that is the server's job. When recording
starts, autofocus is turned off and then exposure (with ISO), white balance and focus are locked,
so aim at the wall first. Both are released when recording stops.

Recording needs 3 GB of free space to start. It stops by itself below 500 MB free or after
10 minutes of recorded time; the capture screen shows the time and space left.

Each recording is a folder in the app's Documents, visible in the Files app under
*On My iPhone > Blocwerk > Scans*. It is exported as one `.bwscan` file (a zip with every entry
stored uncompressed, `manifest.json` first) through the share sheet (AirDrop, Files) from the
capture summary or from the *Scans* tab; export checks there is room for the copy first.

```
Scans/<scanId>/
  manifest.json            schema "blocwerk-scan/1"
  video/seg0-000.mov       HEVC 3840x2160, native sensor orientation; a new piece every 60 s
  depth/f000000.png        raw scene depth, 16-bit millimetres, 0 = no value (5 per second)
  confidence/f000000.png   depth confidence, 8-bit, 0 low to 2 high
  mesh/arkit.ply           ARKit mesh at the end, binary little-endian PLY, world metres, per-face class
```

The manifest follows the server's definition (`docs/scan-package.md` in the Blocwerk repository)
field for field: `schemaVersion`, `scanId`, `wallId` (left out until the app knows the wall),
`startedAt`, `app`, `device`, `video`, `exposureLock`, `wallBox` (the two floor ends and the top
above the first, ARKit world), `segments[]` with their `videos[]` pieces, `frames[]` (every video
frame: session time `t`, segment, column-major camera-to-world `pose`, intrinsics in pixels of the
video frame, `tracking`), `depth[]`, `mesh` and, once the recording is closed without errors,
`files[]` with size and SHA-256. A manifest without `files` is an incomplete recording. Optional fields the server
also takes: `wallBoxReach` (`frontMeters`, `backMeters`), `synthetic`, `coverage` (`percentGreen`,
`patchSizeMeters`, `bins`: patches seen per view bin), each segment's `exposureLock` with
`exposureLocked`, `whiteBalanceLocked` and `focusLocked`, and each frame's `camera` (lens position,
ISO, exposure duration, white-balance gains) to check that the lock held. Times are
`ARFrame.timestamp` seconds. All segments of a package share one ARKit origin.

How depth pixels map onto the 16:9 video frame (the app assumes the video is the middle band of
the 4:3 depth map) still has to be verified with a recording from a device.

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
