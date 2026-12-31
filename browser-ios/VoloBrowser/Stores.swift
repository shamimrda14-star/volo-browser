import Foundation
import Security

/// Bookmarks + history, persisted locally as JSON in UserDefaults.
/// Nothing leaves the device; there is no analytics or telemetry.
final class LibraryStore: ObservableObject {
    @Published private(set) var bookmarks: [Bookmark] = []
    @Published private(set) var history: [HistoryItem] = []

    private let bookmarksKey = "volo.bookmarks.v1"
    private let historyKey = "volo.history.v1"
    private let historyCap = 500

    init() {
        bookmarks = Self.load([Bookmark].self, key: bookmarksKey) ?? []
        history = Self.load([HistoryItem].self, key: historyKey) ?? []
    }

    // MARK: Bookmarks

    func isBookmarked(_ url: URL) -> Bool {
        bookmarks.contains { $0.urlString == url.absoluteString }
    }

    func addBookmark(title: String, url: URL) {
        guard !isBookmarked(url) else { return }
        let name = title.isEmpty ? (url.host ?? url.absoluteString) : title
        bookmarks.insert(Bookmark(title: name, urlString: url.absoluteString), at: 0)
        save(bookmarks, key: bookmarksKey)
    }

    func removeBookmark(_ bookmark: Bookmark) {
        bookmarks.removeAll { $0.id == bookmark.id }
        save(bookmarks, key: bookmarksKey)
    }

    func removeBookmarks(at offsets: IndexSet) {
        bookmarks.remove(atOffsets: offsets)
        save(bookmarks, key: bookmarksKey)
    }

    // MARK: History

    func recordHistory(title: String, url: URL) {
        let name = title.isEmpty ? (url.host ?? url.absoluteString) : title
        history.removeAll { $0.urlString == url.absoluteString }
        history.insert(HistoryItem(title: name, urlString: url.absoluteString), at: 0)
        if history.count > historyCap {
            history = Array(history.prefix(historyCap))
        }
        save(history, key: historyKey)
    }

    func removeHistory(at offsets: IndexSet) {
        history.remove(atOffsets: offsets)
        save(history, key: historyKey)
    }

    func clearHistory() {
        history = []
        save(history, key: historyKey)
    }

    // MARK: Persistence helpers

    private static func load<T: Decodable>(_ type: T.Type, key: String) -> T? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }

    private func save<T: Encodable>(_ value: T, key: String) {
        if let data = try? JSONEncoder().encode(value) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }
}

/// Minimal Keychain wrapper for the user's own Gemini API key.
/// The key is entered by the user in Settings, stored only on this
/// device, and sent only to Google's Gemini API endpoint.
enum KeychainStore {
    private static let service = "com.volobrowser.app"
    private static let account = "gemini_api_key"

    static func save(_ value: String) {
        delete()
        guard !value.isEmpty, let data = value.data(using: .utf8) else { return }
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlock,
        ]
        SecItemAdd(query as CFDictionary, nil)
    }

    static func read() -> String {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data,
              let value = String(data: data, encoding: .utf8) else {
            return ""
        }
        return value
    }

    static func delete() {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
        SecItemDelete(query as CFDictionary)
    }
}
