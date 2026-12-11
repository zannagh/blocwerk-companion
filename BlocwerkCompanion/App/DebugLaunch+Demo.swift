import Foundation

extension DebugLaunch {
    /// `-bwDemoStub YES`: the instance's demo wall is answered from the captured fixtures (the Wide wall, read-only)
    /// instead of the network, for the first-start UI tests. Without it the demo is asked from the active instance.
    static var demoStub: (demo: DemoWall, source: any WallDataSource)? {
        #if DEBUG
        guard UserDefaults.standard.bool(forKey: "bwDemoStub"),
              let wallId = UUID(uuidString: "5c97d764-de30-4729-876a-057113711c6a") else {
            return nil
        }
        let demo = DemoWall(wallId: wallId, name: "The Attic · Demo", readToken: "rt_stub", updatedAt: .now)
        return (demo, FixtureWallDataSource(bundle: fixtureBundle, readOnlyWall: wallId))
        #else
        nil
        #endif
    }

    /// The app's demo wall reader, answered from the fixtures with `-bwDemoStub YES`.
    @MainActor
    static func makeDemoWallReader() -> DemoWallReader {
        let reader = DemoWallReader()
        if let stub = demoStub {
            reader.stub = stub
        }
        return reader
    }
}

extension DebugLaunch {
    /// `-bwFreshInstall YES`: the instance list and choice are forgotten before the app reads them, as on a fresh
    /// install (the first-start UI test). Call before the `InstanceStore` is made.
    @MainActor
    static func forgetInstancesIfFreshInstall(_ defaults: UserDefaults = .standard) {
        #if DEBUG
        guard defaults.bool(forKey: "bwFreshInstall") else {
            return
        }
        for key in InstanceStore.storedKeys {
            defaults.removeObject(forKey: key)
        }
        #endif
    }

    /// `-bwNoWalls YES` (with `-bwWallFixtures YES`): a signed-in reader who has no wall yet.
    static var hidesWalls: Bool {
        #if DEBUG
        UserDefaults.standard.bool(forKey: "bwNoWalls")
        #else
        false
        #endif
    }
}
