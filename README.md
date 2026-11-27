# blocwerk-companion

An iOS companion app for the Blocwerk web app. Used for health data upload and easier wall updates.

## Status

First scaffold:

- Onboarding and settings for the Blocwerk instance address. **Sign-in is not built yet.**
- No capture yet.
- No upload to an instance yet, and no HealthKit.

## Requirements

- Xcode 27.2 or later. No third-party dependencies; the Xcode project is checked in.
- iOS 26, iPhone only. Capture needs a LiDAR iPhone (Pro models). On other devices and in the
  simulator the capture tab says so; the rest of the app works.

New Swift files are picked up from the folders automatically; the project file needs no edit.

## Build and test

```sh
scripts/build.sh              # unsigned compile check for simulator and device
scripts/test.sh               # unit tests on a simulator (SIMULATOR="iPhone 17" picks another)
```

The tests cover the address handling.

## Run on a device

1. Open `BlocwerkCompanion.xcodeproj` in Xcode, signed in with an account of team `5MAFJY995R`.
2. Connect a LiDAR iPhone with Developer Mode on, select it and press Run. Signing is automatic
   (`Signing.xcconfig`); the first run registers the device with the team.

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
