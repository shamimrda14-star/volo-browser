import SwiftUI

@main
struct VoloBrowserApp: App {
    @StateObject private var library: LibraryStore
    @StateObject private var tabManager: TabManager

    init() {
        let library = LibraryStore()
        _library = StateObject(wrappedValue: library)
        _tabManager = StateObject(wrappedValue: TabManager(library: library))
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(library)
                .environmentObject(tabManager)
        }
    }
}
