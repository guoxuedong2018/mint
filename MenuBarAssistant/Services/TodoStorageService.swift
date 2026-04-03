import Foundation

class TodoStorageService {
    private let fileManager = FileManager.default

    private var storageDirectory: URL {
        let appSupport = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        return appSupport.appendingPathComponent("MenuBarAssistant", isDirectory: true)
    }

    private var todosFileURL: URL {
        storageDirectory.appendingPathComponent("todos.json")
    }

    init() {
        ensureDirectoryExists()
    }

    private func ensureDirectoryExists() {
        if !fileManager.fileExists(atPath: storageDirectory.path) {
            try? fileManager.createDirectory(at: storageDirectory, withIntermediateDirectories: true)
        }
    }

    func load() -> [TodoItem] {
        guard fileManager.fileExists(atPath: todosFileURL.path) else {
            return []
        }
        do {
            let data = try Data(contentsOf: todosFileURL)
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            return try decoder.decode([TodoItem].self, from: data)
        } catch {
            print("Failed to load todos: \(error)")
            return []
        }
    }

    func save(_ items: [TodoItem]) {
        do {
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            let data = try encoder.encode(items)
            try data.write(to: todosFileURL, options: .atomic)
        } catch {
            print("Failed to save todos: \(error)")
        }
    }
}
