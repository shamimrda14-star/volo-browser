import SwiftUI
import WebKit

struct ContentView: View {
    @EnvironmentObject private var tabManager: TabManager
    @EnvironmentObject private var library: LibraryStore
    @AppStorage("volo.searchEngine") private var searchEngineRaw = SearchEngine.google.rawValue

    @State private var addressText = ""
    @FocusState private var addressFocused: Bool
    @State private var activeSheet: Sheet?
    @State private var showingFind = false
    @State private var findText = ""

    private enum Sheet: Identifiable {
        case tabs, library, settings, aiChat
        var id: Int { hashValue }
    }

    private var engine: SearchEngine {
        SearchEngine(rawValue: searchEngineRaw) ?? .google
    }

    var body: some View {
        Group {
            if let tab = tabManager.selectedTab {
                browserBody(tab: tab)
            } else {
                ProgressView()
            }
        }
        .sheet(item: $activeSheet) { sheet in
            switch sheet {
            case .tabs:
                TabsView()
            case .library:
                LibraryView { url in
                    tabManager.selectedTab?.load(url)
                }
            case .settings:
                SettingsView()
            case .aiChat:
                AiChatView()
            }
        }
    }

    @ViewBuilder
    private func browserBody(tab: BrowserTab) -> some View {
        // Observe the selected tab so toolbar/address state stays live.
        TabContentView(
            tab: tab,
            addressText: $addressText,
            addressFocused: $addressFocused,
            showingFind: $showingFind,
            findText: $findText,
            onSubmitAddress: { submitAddress(tab: tab) },
            onShowTabs: { activeSheet = .tabs },
            onShowLibrary: { activeSheet = .library },
            onShowSettings: { activeSheet = .settings },
            onShowAIChat: { activeSheet = .aiChat }
        )
        .id(tab.id)
        .onAppear { syncAddressText(tab: tab) }
        .onChange(of: tab.url) { _ in
            if !addressFocused { syncAddressText(tab: tab) }
        }
    }

    private func syncAddressText(tab: BrowserTab) {
        addressText = tab.url?.absoluteString ?? ""
    }

    private func submitAddress(tab: BrowserTab) {
        guard let url = resolveAddressInput(addressText, engine: engine) else { return }
        addressFocused = false
        tab.load(url)
    }
}

/// The browser chrome for one tab. Split out so it can @ObservedObject
/// the tab itself (progress, back/forward state, title).
private struct TabContentView: View {
    @ObservedObject var tab: BrowserTab
    @EnvironmentObject private var tabManager: TabManager
    @EnvironmentObject private var library: LibraryStore

    @Binding var addressText: String
    var addressFocused: FocusState<Bool>.Binding
    @Binding var showingFind: Bool
    @Binding var findText: String

    let onSubmitAddress: () -> Void
    let onShowTabs: () -> Void
    let onShowLibrary: () -> Void
    let onShowSettings: () -> Void
    let onShowAIChat: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            addressBar
            if tab.isLoading {
                ProgressView(value: tab.progress)
                    .progressViewStyle(.linear)
            }
            ZStack(alignment: .bottom) {
                if tab.url == nil {
                    NewTabView(isPrivate: tab.isPrivate) { url in
                        tab.load(url)
                    }
                } else {
                    WebViewRepresentable(webView: tab.webView)
                        .ignoresSafeArea(.container, edges: .bottom)
                }
                if showingFind {
                    findBar
                }
            }
            bottomBar
        }
        .alert("Couldn't load page",
               isPresented: Binding(
                   get: { tab.errorMessage != nil },
                   set: { if !$0 { tab.errorMessage = nil } }
               )) {
            Button("OK", role: .cancel) { tab.errorMessage = nil }
        } message: {
            Text(tab.errorMessage ?? "")
        }
    }

    private var addressBar: some View {
        HStack(spacing: 8) {
            Image(systemName: tab.isPrivate ? "eye.slash.fill" : "lock.fill")
                .font(.caption)
                .foregroundStyle(tab.isPrivate ? Color.purple : Color.secondary)

            TextField(tab.isPrivate ? "Search or enter address (private)" : "Search or enter address",
                      text: $addressText)
                .textFieldStyle(.roundedBorder)
                .keyboardType(.webSearch)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .focused(addressFocused)
                .onSubmit(onSubmitAddress)
                .submitLabel(.go)

            if tab.isLoading {
                Button {
                    tab.stopLoading()
                } label: {
                    Image(systemName: "xmark")
                }
                .accessibilityLabel("Stop loading")
            } else if tab.url != nil {
                Button {
                    tab.reload()
                } label: {
                    Image(systemName: "arrow.clockwise")
                }
                .accessibilityLabel("Reload")
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color(.systemBackground))
    }

    private var findBar: some View {
        HStack(spacing: 10) {
            TextField("Find in page", text: $findText)
                .textFieldStyle(.roundedBorder)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .onSubmit { tab.find(findText) }
            if let message = tab.findMessage {
                Text(message)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Button("Find") { tab.find(findText) }
            Button("Done") {
                showingFind = false
                findText = ""
                tab.findMessage = nil
            }
        }
        .padding(12)
        .background(.ultraThinMaterial)
    }

    private var bottomBar: some View {
        HStack {
            Button {
                tab.goBack()
            } label: {
                Image(systemName: "chevron.left")
            }
            .disabled(!tab.canGoBack)
            .accessibilityLabel("Back")

            Spacer()

            Button {
                tab.goForward()
            } label: {
                Image(systemName: "chevron.right")
            }
            .disabled(!tab.canGoForward)
            .accessibilityLabel("Forward")

            Spacer()

            Button(action: onShowTabs) {
                ZStack {
                    Image(systemName: "square.on.square")
                    Text("\(tabManager.tabs.count)")
                        .font(.caption2.bold())
                        .offset(x: 10, y: -10)
                }
            }
            .accessibilityLabel("Tabs")

            Spacer()

            bookmarkButton

            Spacer()

            Menu {
                Button {
                    tabManager.newTab()
                } label: {
                    Label("New Tab", systemImage: "plus.square.on.square")
                }
                Button {
                    tabManager.newTab(isPrivate: true)
                } label: {
                    Label("New Private Tab", systemImage: "eye.slash")
                }
                Divider()
                Button(action: onShowLibrary) {
                    Label("Bookmarks & History", systemImage: "book")
                }
                Button {
                    showingFind = true
                } label: {
                    Label("Find in Page", systemImage: "magnifyingglass")
                }
                .disabled(tab.url == nil)
                if let url = tab.url {
                    ShareLink(item: url) {
                        Label("Share", systemImage: "square.and.arrow.up")
                    }
                }
                Divider()
                Button(action: onShowAIChat) {
                    Label("AI Chat", systemImage: "sparkles")
                }
                Button(action: onShowSettings) {
                    Label("Settings", systemImage: "gearshape")
                }
            } label: {
                Image(systemName: "ellipsis.circle")
            }
            .accessibilityLabel("Menu")
        }
        .font(.title3)
        .padding(.horizontal, 20)
        .padding(.vertical, 10)
        .background(Color(.systemBackground))
    }

    @ViewBuilder
    private var bookmarkButton: some View {
        if let url = tab.url, !tab.isPrivate {
            let saved = library.isBookmarked(url)
            Button {
                if saved {
                    if let existing = library.bookmarks.first(where: { $0.urlString == url.absoluteString }) {
                        library.removeBookmark(existing)
                    }
                } else {
                    library.addBookmark(title: tab.displayTitle, url: url)
                }
            } label: {
                Image(systemName: saved ? "bookmark.fill" : "bookmark")
            }
            .accessibilityLabel(saved ? "Remove bookmark" : "Add bookmark")
        } else {
            Button(action: onShowLibrary) {
                Image(systemName: "book")
            }
            .accessibilityLabel("Bookmarks and history")
        }
    }
}

private struct WebViewRepresentable: UIViewRepresentable {
    let webView: WKWebView

    func makeUIView(context: Context) -> WKWebView {
        webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}
}
