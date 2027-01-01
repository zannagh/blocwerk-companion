# Blocwerk for iPhone

The iOS app for [Blocwerk](https://github.com/zannagh/blocwerk), the self-hostable app to set, share and track boulders on a home wall or in a gym. It talks to a Blocwerk server (the official one at `blocwerk.app`, or your own) and has no backend of its own. Besides the everyday wall features it films the wall with the LiDAR sensor and uploads the scan, writes your sessions to Apple Health and registers for push notifications.

The app is built for iPhone; an iPad runs it as an iPhone app. Capturing a wall needs a LiDAR iPhone (Pro models); the rest works on every supported iPhone. It needs iOS 26.

## What it does

- **Walls and boulders.** Browse a wall's boulders with filters, open one to see its holds, pull directions and comments, and log attempts, sends, flashes, favourites and projects. Set and revise boulders, rate them, add beta videos and gallery photos. In a gym, a boulder of a section can be logged, rated and commented too.
- **Wall creation from a scan.** *Create Wall* makes the wall, then walks you through filming it and uploads the scan. A signed-out visitor can look at the instance's demo wall without an account.
- **Wall scan.** Tools > Wall scan records 4K video with depth and the ARKit mesh as a `.bwscan` package, guided by four stages (far pass, strips, special areas, close pass). Scans upload to the wall in chunks, can resume, and keep going in the background. They can also be exported as a file. Turning a scan into holds and a 3D model happens on the server and needs a runner there; see the server's README.
- **Wall updates.** Take photos of the panels you changed and send them to the wall's update; review and apply updates; edit and link holds. *Now* and *Then* show a boulder on today's wall or on the wall it was set on, and a hold inventory page lists a wall's holds.
- **Activity.** Start and end a session in the app, on a wall or anywhere else by logging grades, with ratings, a progression chart and a year grid; hangboard and pull-up logs count into the same progression.
- **Apple Health (off until you switch it on).** Reads climbing workouts to set an activity's length, and, with *Save to Health*, writes the sessions you end on the phone or add there afterwards as indoor climbing workouts. Details are in [`docs/app-notes.md`](docs/app-notes.md).
- **Offline.** Ticks, comments and other marks queue on the phone and replay when the connection is back; the instance's demo wall opens offline once it was read.
- **Safety and community.** Report and block from the ⋯ menu of other people's comments, videos, photos and profiles and from a boulder's page; wall admins can review reports and delete comments and videos. The community rules of the instance are shown once before you comment or add media.
- **Account.** Sign in through the instance's web sign-in (the device link), with Sign in with Apple, or with a password. An optional Face ID lock. Push notifications when you allow them.
- **Tools.** A volume calculator with a cutting plan, an angle-change wedge calculator and Wall Training.
- **Instances.** `blocwerk.app` is the default. A self-hosted instance (HTTPS) is added under *Profile > App settings > Blocwerk instances*; each instance keeps its own sign-in.

Links to `/join/…`, `/visit/…` and `/walls/…` of an instance open in the app when they are `https://blocwerk.app` links (the app declares that domain; links of a self-hosted instance open in Safari). An invite link can also be pasted into *Join a wall* on the Walls tab, and an invite is never accepted without the member's yes.

## Build and run

Needs a current Xcode (the project was last upgraded with Xcode 27.2); there are no third-party dependencies and the Xcode project is checked in.

```sh
scripts/build.sh    # unsigned compile check for simulator and device
scripts/test.sh     # unit tests on the iPhone 17 simulator (SIMULATOR="<name>" picks another)
```

To run on a device, open `BlocwerkCompanion.xcodeproj`, select your own team under *Signing & Capabilities* (`Signing.xcconfig` holds the team, the bundle id and the version; you may need a bundle id of your own) and run on a LiDAR iPhone with Developer Mode on. The app uses push notifications, Sign in with Apple and associated domains, which a free Apple account cannot sign: use a paid developer team, or remove those entries from `BlocwerkCompanion.entitlements`. The simulator cannot record a wall; debug builds offer a *Mock scan* instead.

[`docs/app-notes.md`](docs/app-notes.md) describes how the capture, the package format, Apple Health, sign-in and offline replay work, and how to ship your own build.

## Privacy

The scan of a single hold (*Tools > Scan a hold*) stays on the iPhone. Only *Link to a hold* sends something to an instance: the 3D model, never the pictures.

Apple Health access is off until you switch it on, per instance and account. What an instance stores about you is described on its privacy page, `/privacy` (*Profile > App settings > About*).

## Problems and questions

Report security faults privately, see [SECURITY.md](SECURITY.md). To contribute, see [CONTRIBUTING.md](CONTRIBUTING.md). For everything else, open an issue on the [GitHub repository](https://github.com/zannagh/blocwerk-companion/issues). Problems with a hosted instance or a wall's content can also be reported in the app or at `/support` on that instance.

## License

[GNU AGPL v3](LICENSE), like the Blocwerk server. The bundled fonts (Bricolage Grotesque and Manrope) keep their own SIL Open Font License 1.1; see *Settings > Acknowledgements*.
