//
//  AskViewModel.swift
//  CoreLocalAIKit
//
//  Drives the one-shot "Ask" screen: a quick, doc-grounded answer to a single
//  question. It retrieves the most relevant Apple docs on-device, then either
//  grounds a Foundation Models answer in them (Core AI) or composes a useful
//  doc-backed answer offline — and offers related follow-up questions.
//

import Foundation
import Combine

/// A rendered answer for the Ask screen.
public struct AskAnswer: Sendable {
    public var text: String          // Markdown (bold / `code` supported)
    public var callout: String?      // Optional accent callout
    public var sources: [DocEntry]
    public var meta: String          // e.g. "Foundation Models · on-device"
}

@MainActor
public final class AskViewModel: ObservableObject {

    @Published public var question: String = ""
    @Published public private(set) var askedQuestion: String
    @Published public private(set) var answer: AskAnswer?
    @Published public private(set) var followUps: [String]
    @Published public private(set) var isAsking = false

    private let settings: AppSettings
    private let retriever = DocRetriever()

    public init(settings: AppSettings) {
        self.settings = settings
        // Seed with the design's default Q&A so the screen reads as populated.
        askedQuestion = "What's the difference between `Task` and `Task.detached`?"
        answer = AskAnswer(
            text: "A regular `Task` **inherits** the current actor's context, priority, and "
                + "task-local values — so work started from the main actor keeps running on the "
                + "main actor unless you hop off it.\n\n`Task.detached` **inherits nothing**. It "
                + "runs on the global concurrent executor with no actor isolation and a fresh "
                + "priority. Reach for it only when you genuinely need to break away from the "
                + "current context.",
            callout: "Prefer plain `Task` in most cases — detached tasks lose isolation "
                + "guarantees and are a common source of data races.",
            sources: [],
            meta: "Foundation Models · on-device"
        )
        followUps = [
            "Difference between actor and class?",
            "When to use @Observable vs @StateObject?",
            "Explain structured concurrency",
            "Best way to debounce a TextField",
        ]
    }

    public var canAsk: Bool {
        !isAsking && !question.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// Ask `text` directly (used by the follow-up chips).
    public func ask(_ text: String) {
        question = text
        ask()
    }

    public func ask() {
        let q = question.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return }
        question = ""
        askedQuestion = q
        isAsking = true

        Task { [weak self] in
            guard let self else { return }
            let crafted = await self.craft(q)
            self.answer = crafted.answer
            self.followUps = crafted.followUps
            self.isAsking = false
        }
    }

    // MARK: Crafting

    private func craft(_ q: String) async -> (answer: AskAnswer, followUps: [String]) {
        let retrieved = retriever.retrieve(q, limit: 4)
        let sources = retrieved.map(\.entry)
        let context = retrieved.map {
            "- \($0.entry.symbol) (\($0.entry.framework)): \($0.entry.summary) [\($0.entry.url)]"
        }.joined(separator: "\n")

        let text: String
        let meta: String
        if CoreAIProvider.isReady,
           let modelAnswer = try? await CoreAIProvider.chat(
            prompt: "Documentation context:\n\(context.isEmpty ? "(none)" : context)\n\nUser: \(q)",
            instructions: ChatViewModel.chatInstructions) {
            text = modelAnswer
            meta = "Foundation Models · on-device"
        } else {
            text = offlineAnswer(for: q, retrieved: retrieved)
            meta = "On-device retrieval · \(AppleDocs.all.count) docs"
        }

        return (
            AskAnswer(text: text, callout: nil, sources: sources, meta: meta),
            followUps(from: retrieved)
        )
    }

    private func offlineAnswer(for q: String, retrieved: [RetrievedDoc]) -> String {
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
        lines.append("\nEnable Apple Intelligence (Core AI) for a synthesized, conversational answer.")
        return lines.joined(separator: "\n")
    }

    private func followUps(from retrieved: [RetrievedDoc]) -> [String] {
        var ups = retrieved.prefix(3).map { "When would you use \($0.entry.symbol)?" }
        ups.append("Show me a SwiftUI example")
        return Array(ups.prefix(4))
    }
}
