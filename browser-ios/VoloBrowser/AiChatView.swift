import SwiftUI

/// Built-in AI assistant chat, powered by the Google Gemini API.
/// The user pastes their own free Gemini API key in Settings; it is
/// stored only in this device's Keychain and sent only to Google.
/// No API key is shipped with the app.
struct AiChatView: View {
    @Environment(\.dismiss) private var dismiss

    // Same model as the Android app (AiChatActivity.kt, checked 2026-11-27).
    // Google retires models regularly — if replies start failing with a
    // model error, update this one constant to the current free Flash model.
    private static let model = "gemini-3.8-flash"
    private static let maxHistoryMessages = 20

    @State private var messages: [ChatMessage] = []
    @State private var input = ""
    @State private var isSending = false
    @State private var hasKey = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if !hasKey {
                    VStack(spacing: 12) {
                        Image(systemName: "key.fill")
                            .font(.largeTitle)
                            .foregroundStyle(.secondary)
                        Text("No API key yet")
                            .font(.headline)
                        Text("Add your own free Gemini API key in Settings to use AI Chat. Get one free from Google AI Studio.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(32)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    ScrollViewReader { proxy in
                        ScrollView {
                            LazyVStack(alignment: .leading, spacing: 12) {
                                if messages.isEmpty {
                                    Text("Ask anything. Replies come from Google Gemini using your own API key.")
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                        .frame(maxWidth: .infinity, alignment: .center)
                                        .padding(.top, 24)
                                }
                                ForEach(messages) { message in
                                    messageBubble(message)
                                        .id(message.id)
                                }
                                if isSending {
                                    HStack(spacing: 8) {
                                        ProgressView()
                                        Text("Thinking…")
                                            .font(.subheadline)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                            }
                            .padding(16)
                        }
                        .onChange(of: messages.count) { _ in
                            if let last = messages.last {
                                withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
                            }
                        }
                    }

                    Divider()

                    HStack(spacing: 10) {
                        TextField("Message", text: $input, axis: .vertical)
                            .textFieldStyle(.roundedBorder)
                            .lineLimit(1...4)
                        Button {
                            send()
                        } label: {
                            Image(systemName: "arrow.up.circle.fill")
                                .font(.title2)
                        }
                        .disabled(isSending || input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                    .padding(12)
                }
            }
            .navigationTitle("AI Chat")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
                if hasKey && !messages.isEmpty {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Clear") { messages = [] }
                    }
                }
            }
            .onAppear {
                hasKey = !KeychainStore.read().isEmpty
            }
        }
    }

    private func messageBubble(_ message: ChatMessage) -> some View {
        HStack {
            if message.isUser { Spacer(minLength: 40) }
            Text(message.text)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(message.isUser ? Color.accentColor : Color(.systemGray5))
                .foregroundStyle(message.isUser ? Color.white : Color.primary)
                .clipShape(RoundedRectangle(cornerRadius: 16))
            if !message.isUser { Spacer(minLength: 40) }
        }
    }

    private func send() {
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, !isSending else { return }
        input = ""
        messages.append(ChatMessage(isUser: true, text: text))
        isSending = true

        let history = Array(messages.suffix(Self.maxHistoryMessages))
        Task {
            let reply: String
            do {
                reply = try await Self.callGemini(apiKey: KeychainStore.read(), history: history)
            } catch {
                reply = "Sorry, that request failed: \(error.localizedDescription)"
            }
            await MainActor.run {
                messages.append(ChatMessage(isUser: false, text: reply))
                isSending = false
            }
        }
    }

    private static func callGemini(apiKey: String, history: [ChatMessage]) async throws -> String {
        let url = URL(string: "https://generativelanguage.googleapis.com/v1beta/models/\(model):generateContent")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(apiKey, forHTTPHeaderField: "x-goog-api-key")

        let payload = GeminiRequest(contents: history.map { message in
            GeminiRequest.Content(
                role: message.isUser ? "user" : "model",
                parts: [GeminiRequest.Part(text: message.text)]
            )
        })
        request.httpBody = try JSONEncoder().encode(payload)

        let (data, response) = try await URLSession.shared.data(for: request)
        if let http = response as? HTTPURLResponse, http.statusCode != 200 {
            let detail = String(data: data, encoding: .utf8) ?? ""
            throw NSError(domain: "VoloBrowser.Gemini", code: http.statusCode,
                          userInfo: [NSLocalizedDescriptionKey: "Gemini API error \(http.statusCode). \(detail.prefix(200))"])
        }

        let decoded = try JSONDecoder().decode(GeminiResponse.self, from: data)
        let text = decoded.candidates?
            .first?.content?.parts?
            .compactMap { $0.text }
            .joined(separator: "\n") ?? ""
        return text.isEmpty ? "The model returned an empty reply." : text
    }
}

struct ChatMessage: Identifiable {
    let id = UUID()
    let isUser: Bool
    let text: String
}

private struct GeminiRequest: Encodable {
    struct Part: Encodable { let text: String }
    struct Content: Encodable {
        let role: String
        let parts: [Part]
    }
    let contents: [Content]
}

private struct GeminiResponse: Decodable {
    struct Part: Decodable { let text: String? }
    struct Content: Decodable { let parts: [Part]? }
    struct Candidate: Decodable { let content: Content? }
    let candidates: [Candidate]?
}
