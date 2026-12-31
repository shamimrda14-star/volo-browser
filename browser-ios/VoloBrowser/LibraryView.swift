import SwiftUI

/// Bookmarks and history, with open / delete / clear.
struct LibraryView: View {
    @EnvironmentObject private var library: LibraryStore
    @Environment(\.dismiss) private var dismiss

    let onOpen: (URL) -> Void

    @State private var section = 0 // 0 = bookmarks, 1 = history
    @State private var searchText = ""

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("Section", selection: $section) {
                    Text("Bookmarks").tag(0)
                    Text("History").tag(1)
                }
                .pickerStyle(.segmented)
                .padding(12)

                if section == 0 {
                    bookmarksList
                } else {
                    historyList
                }
            }
            .navigationTitle("Library")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $searchText, prompt: section == 0 ? "Search bookmarks" : "Search history")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
                if section == 1 && !library.history.isEmpty {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Clear", role: .destructive) { library.clearHistory() }
                    }
                }
            }
        }
    }

    private var filteredBookmarks: [Bookmark] {
        guard !searchText.isEmpty else { return library.bookmarks }
        return library.bookmarks.filter {
            $0.title.localizedCaseInsensitiveContains(searchText)
                || $0.urlString.localizedCaseInsensitiveContains(searchText)
        }
    }

    private var filteredHistory: [HistoryItem] {
        guard !searchText.isEmpty else { return library.history }
        return library.history.filter {
            $0.title.localizedCaseInsensitiveContains(searchText)
                || $0.urlString.localizedCaseInsensitiveContains(searchText)
        }
    }

    private var bookmarksList: some View {
        List {
            if filteredBookmarks.isEmpty {
                Text("No bookmarks yet. Tap the bookmark icon while browsing to save a page.")
                    .foregroundStyle(.secondary)
            }
            ForEach(filteredBookmarks) { bookmark in
                Button {
                    if let url = bookmark.url {
                        onOpen(url)
                        dismiss()
                    }
                } label: {
                    row(title: bookmark.title, subtitle: bookmark.urlString, systemImage: "bookmark.fill")
                }
                .buttonStyle(.plain)
            }
            .onDelete { offsets in
                // Map filtered offsets back to the stored bookmarks.
                let toDelete = offsets.map { filteredBookmarks[$0] }
                toDelete.forEach { library.removeBookmark($0) }
            }
        }
        .listStyle(.plain)
    }

    private var historyList: some View {
        List {
            if filteredHistory.isEmpty {
                Text("No history yet.")
                    .foregroundStyle(.secondary)
            }
            ForEach(filteredHistory) { item in
                Button {
                    if let url = item.url {
                        onOpen(url)
                        dismiss()
                    }
                } label: {
                    row(title: item.title, subtitle: item.urlString, systemImage: "clock.arrow.circlepath")
                }
                .buttonStyle(.plain)
            }
            .onDelete { offsets in
                if searchText.isEmpty {
                    library.removeHistory(at: offsets)
                }
            }
        }
        .listStyle(.plain)
    }

    private func row(title: String, subtitle: String, systemImage: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: systemImage)
                .foregroundStyle(.secondary)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
    }
}

/// Open-tabs list: switch, close, new tab, new private tab.
struct TabsView: View {
    @EnvironmentObject private var tabManager: TabManager
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                ForEach(tabManager.tabs) { tab in
                    Button {
                        tabManager.select(tab)
                        dismiss()
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: tab.isPrivate ? "eye.slash.fill" : "globe")
                                .foregroundStyle(tab.isPrivate ? Color.purple : Color.secondary)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(tab.displayTitle)
                                    .foregroundStyle(.primary)
                                    .lineLimit(1)
                                Text(tab.url?.absoluteString ?? (tab.isPrivate ? "Private browsing" : "New tab"))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }
                            Spacer()
                            if tab.id == tabManager.selectedTabID {
                                Image(systemName: "checkmark")
                                    .foregroundStyle(Color.accentColor)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                    .swipeActions(edge: .trailing) {
                        Button(role: .destructive) {
                            tabManager.closeTab(tab)
                        } label: {
                            Label("Close", systemImage: "xmark")
                        }
                    }
                }
            }
            .listStyle(.plain)
            .navigationTitle("Tabs (\(tabManager.tabs.count))")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        tabManager.newTab(isPrivate: true)
                        dismiss()
                    } label: {
                        Label("Private", systemImage: "eye.slash")
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        tabManager.newTab()
                        dismiss()
                    } label: {
                        Label("New Tab", systemImage: "plus")
                    }
                }
            }
        }
    }
}
