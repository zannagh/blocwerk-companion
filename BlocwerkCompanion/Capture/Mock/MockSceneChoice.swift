import Foundation

/// Which scene the mock scan films, from the developer settings. A model is read from a folder
/// given by `-mockModelPath <folder>` or the `BLOCWERK_MOCK_MODEL` environment variable; its
/// files stay outside the app.
enum MockSceneChoice: String, CaseIterable, Sendable {
    case synthetic
    case model

    static let settingKey = "mockScene"
    static let pathKey = "mockModelPath"

    var title: String {
        switch self {
        case .synthetic: "Synthetic wall"
        case .model: "Wall model"
        }
    }

    static var modelFolder: URL? {
        let path = UserDefaults.standard.string(forKey: pathKey)
            ?? ProcessInfo.processInfo.environment["BLOCWERK_MOCK_MODEL"]
        return path.map { URL(filePath: $0, directoryHint: .isDirectory) }
    }

    static var current: MockSceneChoice {
        UserDefaults.standard.string(forKey: settingKey).flatMap(MockSceneChoice.init) ?? .synthetic
    }

    /// The chosen scene; the synthetic wall when the model cannot be read, with the reason.
    static func load() async -> (scene: any MockScene, problem: String?) {
        guard current == .model else {
            return (SyntheticWall.home(), nil)
        }
        guard let folder = modelFolder else {
            return (SyntheticWall.home(), "No model folder: start with -mockModelPath <folder>.")
        }
        do {
            return (try await ModelScene.load(from: folder), nil)
        } catch {
            return (SyntheticWall.home(), "The model could not be read: \(error.localizedDescription)")
        }
    }
}
