import SwiftUI
import WebKit

struct SettingsView: View {
    @EnvironmentObject private var library: LibraryStore
    @Environment(\.dismiss) private var dismiss

    @AppStorage("volo.searchEngine") private var searchEngineRaw = SearchEngine.google.rawValue
    @State private var apiKeyInput = ""
    @State private var hasSavedKey = false
    @State private var showingClearHistoryConfirm = false
    @State private var showingClearDataConfirm = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Search") {
                    Picker("Search engine", selection: $searchEngineRaw) {
                        ForEach(SearchEngine.allCases) { engine in
                            Text(engine.displayName).tag(engine.rawValue)
                        }
                    }
                }

                Section {
                    SecureField("Gemini API key", text: $apiKeyInput)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    HStack {
                        Button("Save key") {
                            KeychainStore.save(apiKeyInput.trimmingCharacters(in: .whitespacesAndNewlines))
                            apiKeyInput = ""
                            hasSavedKey = !KeychainStore.read().isEmpty
                        }
                        .disabled(apiKeyInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        Spacer()
                        if hasSavedKey {
                            Button("Remove key", role: .destructive) {
                                KeychainStore.delete()
                                hasSavedKey = false
                            }
                        }
                    }
                    Text(hasSavedKey
                         ? "A key is saved in this device's Keychain. It is sent only to Google's Gemini API."
                         : "Paste your own free Gemini API key from Google AI Studio to use AI Chat. No key is shipped with the app.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                } header: {
                    Text("AI Chat")
                }

                Section("Privacy") {
                    Button("Clear history", role: .destructive) {
                        showingClearHistoryConfirm = true
                    }
                    Button("Clear cookies and site data", role: .destructive) {
                        showingClearDataConfirm = true
                    }
                    Text("Volo Browser collects no data. There is no analytics or telemetry in this app.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section("About") {
                    LabeledContent("Version", value: appVersion)
                    LabeledContent("Bundle ID", value: "com.volobrowser.app")
                }
            }
            .navigationTitle("Settings")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .onAppear {
                hasSavedKey = !KeychainStore.read().isEmpty
            }
            .confirmationDialog("Clear all browsing history?",
                                isPresented: $showingClearHistoryConfirm,
                                titleVisibility: .visible) {
                Button("Clear history", role: .destructive) { library.clearHistory() }
                Button("Cancel", role: .cancel) {}
            }
            .confirmationDialog("Clear cookies and site data?",
                                isPresented: $showingClearDataConfirm,
                                titleVisibility: .visible) {
                Button("Clear site data", role: .destructive) {
                    WKWebsiteDataStore.default().removeData(
                        ofTypes: WKWebsiteDataStore.allWebsiteDataTypes(),
                        modifiedSince: .distantPast
                    ) {}
                }
                Button("Cancel", role: .cancel) {}
            }
        }
    }

    private var appVersion: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.1.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(version) (\(build))"
    }
}
