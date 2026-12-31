import Foundation

/// Search engines offered in Settings. Google is the default,
/// matching the Android and desktop versions of Volo Browser.
enum SearchEngine: String, CaseIterable, Identifiable {
    case google
    case duckduckgo
    case bing

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .google: return "Google"
        case .duckduckgo: return "DuckDuckGo"
        case .bing: return "Bing"
        }
    }

    func searchURL(for query: String) -> URL {
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-._~"))
        let encoded = query.addingPercentEncoding(withAllowedCharacters: allowed) ?? query
        let base: String
        switch self {
        case .google: base = "https://www.google.com/search?q="
        case .duckduckgo: base = "https://duckduckgo.com/?q="
        case .bing: base = "https://www.bing.com/search?q="
        }
        // The base strings are valid URL prefixes and the query is
        // percent-encoded, so this URL is always well-formed.
        return URL(string: base + encoded)!
    }
}

/// Turns whatever the user typed in the address bar into a URL:
/// a full URL, a bare domain (https:// is added), or a search query.
func resolveAddressInput(_ input: String, engine: SearchEngine) -> URL? {
    let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !text.isEmpty else { return nil }

    if let url = URL(string: text),
       let scheme = url.scheme?.lowercased(),
       scheme == "http" || scheme == "https" {
        return url
    }

    let looksLikeDomain = !text.contains(" ")
        && text.contains(".")
        && !text.hasPrefix(".")
        && !text.hasSuffix(".")
    if looksLikeDomain, let url = URL(string: "https://" + text) {
        return url
    }

    return engine.searchURL(for: text)
}

struct Bookmark: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var title: String
    var urlString: String
    var dateAdded: Date = Date()

    var url: URL? { URL(string: urlString) }
}

struct HistoryItem: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var title: String
    var urlString: String
    var dateVisited: Date = Date()

    var url: URL? { URL(string: urlString) }
}

struct Shortcut: Identifiable {
    let id = UUID()
    let title: String
    let urlString: String
    let systemImage: String

    var url: URL? { URL(string: urlString) }
}

/// New-tab shortcut tiles (plain links only).
let defaultShortcuts: [Shortcut] = [
    Shortcut(title: "Google", urlString: "https://www.google.com", systemImage: "magnifyingglass"),
    Shortcut(title: "YouTube", urlString: "https://www.youtube.com", systemImage: "play.rectangle.fill"),
    Shortcut(title: "Wikipedia", urlString: "https://www.wikipedia.org", systemImage: "book.fill"),
    Shortcut(title: "GitHub", urlString: "https://github.com", systemImage: "chevron.left.forwardslash.chevron.right"),
]

/// Recommended tiles, mirrored from the desktop app's sponsored.json.
/// Plain links only — no ad network, no tracking, no AdSense/AdMob code.
let recommendedTiles: [Shortcut] = [
    Shortcut(title: "The Airport Guide", urlString: "https://theairportguide24.blogspot.com/", systemImage: "airplane"),
    Shortcut(title: "The Movie Verdict", urlString: "https://themovieverdict24.blogspot.com/", systemImage: "film.fill"),
    Shortcut(title: "Mr Phone", urlString: "https://mrphonereview24.blogspot.com/", systemImage: "iphone"),
    Shortcut(title: "Video Downloader", urlString: "https://muse.ai/s/video-downloader-hm6xzxnlwxmxhlxf/lDbqiC0qxlJ0QHF_9-2tAQlmSWaaMId0NAR7YEnCZMY", systemImage: "arrow.down.circle.fill"),
]
