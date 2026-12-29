import SwiftUI
import LocalAuthentication
import LocalLLMClient
import LocalLLMClientLlama

struct Message: Identifiable {
    let id = UUID()
    let text: String
    let isUser: Bool
}

@MainActor
final class ChatEngine: ObservableObject {
    @Published var status = "モデル未準備"
    private var respondClosure: ((String) async throws -> String)?

    func reply(to prompt: String) async -> String {
        do {
            if respondClosure == nil {
                status = "初回だけモデルをダウンロード中…"
                let model = LLMSession.DownloadModel.llama(
                    id: "Qwen/Qwen2.5-1.5B-Instruct-GGUF",
                    model: "qwen2.5-1.5b-instruct-q4_k_m.gguf",
                    parameter: .init(temperature: 0.7, topK: 40, topP: 0.9)
                )
                try await model.downloadModel { _ in }
                let session = LLMSession(model: model)
                session.messages = [.system("あなたは端末内で動く、簡潔で役立つ日本語アシスタントです。")]
                respondClosure = { text in
                    try await session.respond(to: text)
                }
                status = "オフライン準備完了"
            }
            guard let respondClosure else { return "モデルの準備に失敗した。" }
            return try await respondClosure(prompt)
        } catch {
            status = "エラー"
            return "エラー: \(error.localizedDescription)"
        }
    }
}

struct ContentView: View {
    @State private var unlocked = false
    @State private var messages: [Message] = [
        Message(text: "オフラインAIだよ。端末内だけで会話する。", isUser: false)
    ]
    @State private var input = ""
    @State private var isThinking = false
    @StateObject private var engine = ChatEngine()

    var body: some View {
        Group {
            if unlocked { chatView } else { lockView }
        }
        .task { await authenticate() }
    }

    private var lockView: some View {
        VStack(spacing: 16) {
            Image(systemName: "lock.fill").font(.largeTitle)
            Text("Offline AI").font(.title.bold())
            Button("Face ID / パスコードで開く") {
                Task { await authenticate() }
            }
            .buttonStyle(.borderedProminent)
        }
        .padding()
    }

    private var chatView: some View {
        NavigationStack {
            VStack {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 10) {
                            ForEach(messages) { message in
                                HStack {
                                    if message.isUser { Spacer() }
                                    Text(message.text)
                                        .padding(10)
                                        .background(message.isUser ? Color.blue : Color.gray.opacity(0.2))
                                        .foregroundStyle(message.isUser ? .white : .primary)
                                        .clipShape(RoundedRectangle(cornerRadius: 14))
                                    if !message.isUser { Spacer() }
                                }
                                .id(message.id)
                            }
                            if isThinking { ProgressView("考え中…") }
                        }
                        .padding()
                    }
                    .onChange(of: messages.count) { _ in
                        if let last = messages.last {
                            withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
                        }
                    }
                }
                Text(engine.status).font(.caption).foregroundStyle(.secondary)
                HStack {
                    TextField("メッセージ", text: $input, axis: .vertical)
                        .textFieldStyle(.roundedBorder)
                    Button("送信") { Task { await send() } }
                        .disabled(input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isThinking)
                }
                .padding()
            }
            .navigationTitle("Offline AI")
            .toolbar {
                Button("ロック") { unlocked = false }
            }
        }
    }

    @MainActor
    private func authenticate() async {
        let context = LAContext()
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) else {
            unlocked = false
            return
        }
        do {
            unlocked = try await context.evaluatePolicy(
                .deviceOwnerAuthentication,
                localizedReason: "自分だけが開けるように認証します"
            )
        } catch {
            unlocked = false
        }
    }

    @MainActor
    private func send() async {
        let prompt = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !prompt.isEmpty else { return }
        input = ""
        messages.append(Message(text: prompt, isUser: true))
        isThinking = true
        defer { isThinking = false }
        messages.append(Message(text: await reply(to: prompt), isUser: false))
    }

    private func reply(to prompt: String) async -> String {
        await engine.reply(to: prompt)
    }
}
