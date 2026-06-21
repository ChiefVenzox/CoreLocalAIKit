//
//  ChatViewModel.swift
//  CoreLocalAIKit
//
//  Drives the documentation-grounded chat (RAG). For each turn it retrieves the
//  most relevant Apple docs on-device, then either grounds the Foundation Models
//  answer in them (Core AI) or composes a useful doc-backed answer offline. When
//  the request is a build request, it also crafts a live preview.
//

import Foundation
import Combine

public struct ChatMessage: Identifiable, Sendable {
    public enum Role: Sendable { case user, assistant }
    public let id = UUID()
    public var role: Role
    public var text: String
    public var sources: [DocEntry] = []
    public var node: UINode? = nil
    public var spec: ComponentSpec? = nil
    public var code: String? = nil
    public var isLoading: Bool = false
}

@MainActor
public final class ChatViewModel: ObservableObject {

    @Published public var input: String = ""
    @Published public private(set) var messages: [ChatMessage] = []
    @Published public private(set) var isResponding = false

    private let settings: AppSettings
    private let retriever = DocRetriever()
    private let componentGenerator = ComponentGenerator()
    private let screenComposer = ScreenComposer()

    public init(settings: AppSettings) {
        self.settings = settings
        messages = [ChatMessage(
            role: .assistant,
            text: "Ask me to explain an Apple API or to build UI. I search Apple's "
                + "documentation on-device and ground my answer in it. Try: "
                + "“build a settings screen with a toggle and a slider”."
        )]
    }

    public var canSend: Bool {
        !isResponding && !input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    public func send() {
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        input = ""
        messages.append(ChatMessage(role: .user, text: text))

        let placeholder = ChatMessage(role: .assistant, text: "", isLoading: true)
        messages.append(placeholder)
        let placeholderID = placeholder.id
        isResponding = true

        Task { [weak self] in
            guard let self else { return }
            let reply = await self.craft(text)
            if let index = self.messages.firstIndex(where: { $0.id == placeholderID }) {
                self.messages[index] = reply
            }
            self.isResponding = false
        }
    }

    public func clear() {
        messages = Array(messages.prefix(1))
    }

    // MARK: Crafting a turn

    private func craft(_ text: String) async -> ChatMessage {
        let retrieved = retriever.retrieve(text, limit: 4)
        let sources = retrieved.map(\.entry)
        let context = retrieved.map {
            "- \($0.entry.symbol) (\($0.entry.framework)): \($0.entry.summary) [\($0.entry.url)]"
        }.joined(separator: "\n")

        // 1. Build a live preview when the request asks to build something.
        var node: UINode?
        var spec: ComponentSpec?
        var code: String?
        if isBuildRequest(text) {
            if let composed = screenComposer.compose(for: text) {
                node = composed.node; code = composed.code
            } else if let comp = componentGenerator.component(for: text) {
                spec = comp.spec; code = comp.code
            } else if CoreAIProvider.isReady,
                      let n = try? await CoreAIProvider.generateUITree(for: grounded(text, context)) {
                node = n; code = UINodeCodeWriter.code(for: n)
            }
        }

        // 2. Compose the answer text — grounded by the model, or doc-backed offline.
        let answer: String
        if CoreAIProvider.isReady,
           let modelAnswer = try? await CoreAIProvider.chat(
            prompt: "Documentation context:\n\(context.isEmpty ? "(none)" : context)\n\nUser: \(text)",
            instructions: Self.chatInstructions) {
            answer = modelAnswer
        } else {
            answer = offlineAnswer(for: text, retrieved: retrieved, built: node != nil || spec != nil)
        }

        return ChatMessage(role: .assistant, text: answer, sources: sources,
                           node: node, spec: spec, code: code)
    }

    private func grounded(_ text: String, _ context: String) -> String {
        context.isEmpty ? text
            : "\(text)\n\nPrefer these SwiftUI APIs where relevant:\n\(context)"
    }

    private func isBuildRequest(_ text: String) -> Bool {
        !isQuestion(text)
    }

    private func isQuestion(_ text: String) -> Bool {
        let lower = text.lowercased()
        if lower.contains("?") { return true }
        let starters = ["what", "how", "why", "when", "where", "which", "who", "is ", "are ", "can ",
                        "does", "explain", "nedir", "nasıl", "niçin", "neden", "ne ", "açıkla"]
        return starters.contains { lower.hasPrefix($0) }
    }

    private func offlineAnswer(for text: String, retrieved: [RetrievedDoc], built: Bool) -> String {
        guard !retrieved.isEmpty else {
            return "I couldn't find a matching Apple API in the on-device knowledge base. "
                + "Turn on Apple Intelligence (Core AI) for free-form answers, or rephrase."
        }
        var lines = ["Based on Apple's documentation, the most relevant APIs:"]
        for doc in retrieved.prefix(3) {
            lines.append("\n• **\(doc.entry.symbol)** — \(doc.entry.summary)")
            if !doc.entry.snippet.isEmpty {
                lines.append("```swift\n\(doc.entry.snippet)\n```")
            }
        }
        if built {
            lines.append("\nI also crafted a live preview below from these APIs.")
        } else {
            lines.append("\nEnable Apple Intelligence (Core AI) for a synthesized, conversational answer.")
        }
        return lines.joined(separator: "\n")
    }

    static let chatInstructions = """
    You are an Apple-platforms documentation assistant embedded in an Xcode tool. \
    Answer using ONLY the provided documentation context — reference the relevant \
    API symbols by name and include a short Swift snippet when helpful. Be concise \
    and technical. Do not invent APIs that aren't in the context.
    """
}
