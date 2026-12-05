import SwiftUI

/// The mock scan's settings: on or off in release builds (debug builds and the simulator always
/// have it), and which scene it films.
struct DeveloperSection: View {
    @AppStorage(MockScanAvailability.settingKey) private var mockScan = false
    @AppStorage(MockSceneChoice.settingKey) private var scene = MockSceneChoice.synthetic.rawValue

    var body: some View {
        BWCard(title: "Developer") {
            if MockScanAvailability.isBuiltIn {
                SettingsValueRow(title: "Mock scan", value: "Always on in this build")
            } else {
                Toggle(isOn: $mockScan) {
                    Text("Mock scan")
                        .bwFont(.body)
                        .foregroundStyle(.bwText)
                }
                .tint(.bwAccent)
            }
            Picker("Mock scene", selection: $scene) {
                ForEach(MockSceneChoice.allCases, id: \.rawValue) { choice in
                    Text(choice.title).tag(choice.rawValue)
                }
            }
            .pickerStyle(.segmented)
            Text(folderText)
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
        }
    }

    private var folderText: String {
        let purpose = "A scene and camera path that run the capture screen without a LiDAR scanner and write a synthetic package."
        guard let folder = MockSceneChoice.modelFolder else {
            return purpose + " A wall model needs -mockModelPath <folder> or BLOCWERK_MOCK_MODEL."
        }
        return purpose + " Model folder: \(folder.path)"
    }
}
