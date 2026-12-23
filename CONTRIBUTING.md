# Contributing

Bug reports, ideas and pull requests are welcome. For security faults see [SECURITY.md](SECURITY.md) instead of opening an issue.

## Build and test

You need a current Xcode. These need no Apple developer team and no signing:

```sh
scripts/build.sh     # unsigned compile check for simulator and device
scripts/test.sh      # unit tests on the iPhone 17 simulator
scripts/uitest.sh    # UI tests on fixture screens
```

`SIMULATOR="<name>"` picks another simulator for the tests. `ONLY=BlocwerkCompanionUITests/<class>` narrows the UI tests. New Swift files are picked up from the folders; the project file needs no edit.

To run on your own iPhone see *Build and run* in the [README](README.md). The camera and ARKit code is only checked on a device. More detail is in [`docs/app-notes.md`](docs/app-notes.md).

## Pull requests

- Keep them small: one change per pull request.
- Write the title as a [conventional commit](https://www.conventionalcommits.org/), for example `fix: a tapped notification no longer ends the app`.
- Add or update tests for what you change, and run them. Say what you could only check by hand, or not at all.
- Do not commit keys, provisioning profiles, `.env` files or real wall scans.

## Licence of contributions

The app is licensed under the [GNU AGPL v3](LICENSE). The project also distributes it through Apple. By contributing you agree that your code is under the AGPL v3, and that the project may also distribute it through TestFlight and the App Store. Only contribute code that you have the right to give on these terms.
