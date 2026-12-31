import Foundation

/// Owns the open tabs. Non-private tab URLs are saved and restored on
/// relaunch; private tabs are never persisted.
final class TabManager: ObservableObject {
    @Published private(set) var tabs: [BrowserTab] = []
    @Published var selectedTabID: UUID?

    private let library: LibraryStore
    private let restoreKey = "volo.openTabURLs.v1"

    init(library: LibraryStore) {
        self.library = library

        let savedURLs = UserDefaults.standard.stringArray(forKey: restoreKey) ?? []
        if savedURLs.isEmpty {
            let tab = makeTab(isPrivate: false)
            tabs = [tab]
            selectedTabID = tab.id
        } else {
            tabs = savedURLs.compactMap { URL(string: $0) }.map { url in
                let tab = makeTab(isPrivate: false)
                tab.load(url)
                return tab
            }
            if tabs.isEmpty {
                tabs = [makeTab(isPrivate: false)]
            }
            selectedTabID = tabs.first?.id
        }
    }

    var selectedTab: BrowserTab? {
        tabs.first { $0.id == selectedTabID } ?? tabs.first
    }

    @discardableResult
    func newTab(isPrivate: Bool = false, url: URL? = nil) -> BrowserTab {
        let tab = makeTab(isPrivate: isPrivate)
        tabs.append(tab)
        selectedTabID = tab.id
        if let url {
            tab.load(url)
        }
        persistOpenTabs()
        return tab
    }

    func closeTab(_ tab: BrowserTab) {
        guard let index = tabs.firstIndex(where: { $0.id == tab.id }) else { return }
        let wasSelected = selectedTabID == tab.id
        tabs.remove(at: index)
        if tabs.isEmpty {
            let fresh = makeTab(isPrivate: false)
            tabs = [fresh]
            selectedTabID = fresh.id
        } else if wasSelected {
            selectedTabID = tabs[min(index, tabs.count - 1)].id
        }
        persistOpenTabs()
    }

    func select(_ tab: BrowserTab) {
        selectedTabID = tab.id
    }

    private func makeTab(isPrivate: Bool) -> BrowserTab {
        let tab = BrowserTab(isPrivate: isPrivate)
        tab.onPageLoaded = { [weak self] title, url in
            guard let self else { return }
            self.library.recordHistory(title: title, url: url)
            self.persistOpenTabs()
        }
        return tab
    }

    private func persistOpenTabs() {
        let urls = tabs
            .filter { !$0.isPrivate }
            .compactMap { $0.url?.absoluteString }
        UserDefaults.standard.set(urls, forKey: restoreKey)
    }
}
