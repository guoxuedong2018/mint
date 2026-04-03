import Foundation
import Combine

class SettingsService: ObservableObject {
    private let defaults = UserDefaults.standard

    private enum Keys {
        static let apiBaseURL = "apiBaseURL"
        static let apiKey = "apiKey"
        static let modelName = "modelName"
        static let enableThinking = "enableThinking"
    }

    @Published var settings: AppSettings

    init() {
        self.settings = AppSettings(
            apiBaseURL: UserDefaults.standard.string(forKey: Keys.apiBaseURL) ?? AppSettings.default.apiBaseURL,
            apiKey: UserDefaults.standard.string(forKey: Keys.apiKey) ?? AppSettings.default.apiKey,
            modelName: UserDefaults.standard.string(forKey: Keys.modelName) ?? AppSettings.default.modelName,
            enableThinking: UserDefaults.standard.object(forKey: Keys.enableThinking) as? Bool ?? AppSettings.default.enableThinking
        )
    }

    func save() {
        defaults.set(settings.apiBaseURL, forKey: Keys.apiBaseURL)
        defaults.set(settings.apiKey, forKey: Keys.apiKey)
        defaults.set(settings.modelName, forKey: Keys.modelName)
        defaults.set(settings.enableThinking, forKey: Keys.enableThinking)
    }
}
