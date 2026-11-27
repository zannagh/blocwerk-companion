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
   four times (patches facing down, like an overhang, also need a view from below). Only views
   from 0.5 to 2 m and flatter than 65° count. The percentage is the green share of the area; the
   strip at the bottom shows the whole wall. Hints say when to step back, come closer, move more
   slowly, add light or aim up into the overhang.
3. **Pause / resume** closes the segment and starts a new one in the same package. Leaving the app,
   an interruption or a hot iPhone pause too. On return ARKit looks for the old origin for 20 s;
   if it is not found, the next segment gets a new origin and the wall has to be marked again.
4. **Finish** (suggested from 90 % green, "finish anyway" below) saves the mesh and closes the
   package; the summary offers the `.bwscan` export.

## Capture packages (`blocwerk-scan/1`)

A capture is **4K video** (ARKit's 4K video format, HEVC, about 30 Mbit/s, so roughly 225 MB per
minute) plus data for every frame. There are no stills and the app picks no keyframes; that is the
server's job. When recording starts, exposure (with ISO), white balance and focus are locked, so aim
at the wall first. ARKit's autofocus is off while recording so that it does not undo the focus lock.
Both are released when recording stops. Every line of `frames.jsonl` has the camera's lens position,
ISO, exposure duration and white-balance gains, which shows whether the lock held (not yet checked
on a device).

Recording needs 3 GB of free space to start. It stops by itself below 500 MB free or after
10 minutes of recorded time; the capture screen shows the time and space left.

Each recording is a folder in the app's Documents, visible in the Files app under
*On My iPhone > Blocwerk > Scans*. It is exported as one `.bwscan` file (a zip with every entry
stored uncompressed, `manifest.json` first) through the share sheet (AirDrop, Files) from the
capture summary or from the *Scans* tab.

```
Scans/<scanId>/
  manifest.json            schemaVersion 1, schema "blocwerk-scan/1"
  video/seg0-000.mov       4K HEVC of segment 0, native sensor orientation; seg1-000.mov, ...
  frames.jsonl             one line per video frame: segment, pose, intrinsics, times, exposure, tracking
  depth/f000000.png        raw scene depth, 16-bit millimetres, 0 = no value (5 per second)
  confidence/f000000.png   depth confidence, 8-bit, 0 low to 2 high
  mesh/arkit.ply           ARKit mesh at the end, binary little-endian PLY, world metres, per-face class
```

The manifest has a `conventions` object that explains every unit and frame, plus:

- `segments[]`: `id`, `worldFrame`, `start`/`end` (ARFrame timestamps), `frameCount`, `video`
  (`file`, `codec`, `width`, `height`, `timeOffset` = timestamp of the video's first frame) and the
  `cameraLock` of that segment. Pausing closes a segment; resuming starts the next one in the same
  package. Segments with the same `worldFrame` share one ARKit origin; a new number means ARKit
  could not find the old origin again and the server has to register that segment to the others.
- `wallBox`: `floorStart`, `floorEnd` and `top` in ARKit world, with `width`, `height`, `front`
  (metres out of the wall), `back`, `normal` (out of the wall) and its `worldFrame`.
- `mesh`: `file`, `format`, `vertexCount`, `faceCount`, `worldFrame`.
- `coverage`: the coverage helper's result (`patchSize`, `patchCount`, `area`, `greenFraction`).
- `synthetic`: true for packages from the mock scan; `wallId` once the app knows the wall.
- Once the recording is closed (`complete: true`), `files[]` with size and SHA-256 of every file.

The planned binary pose stream and 60 s video pieces are replaced by `frames.jsonl` and one video
per segment. How depth pixels map onto the 16:9 video frame still has to be verified with a
recording from a device.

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
