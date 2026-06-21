//
//  DocRetriever.swift
//  CoreLocalAIKit
//
//  The "R" in RAG: ranks documentation entries against a query using on-device
//  machine learning — Apple's NaturalLanguage sentence embeddings — blended with
//  keyword overlap as a robust fallback. Everything runs locally.
//

import Foundation
import NaturalLanguage

final class DocRetriever: @unchecked Sendable {

    private let entries: [DocEntry]
    private let embedding = NLEmbedding.sentenceEmbedding(for: .english)
    /// Cache of entry embedding vectors, computed lazily.
    private var vectorCache: [String: [Double]] = [:]
    private let lock = NSLock()

    init(entries: [DocEntry] = AppleDocs.all) {
        self.entries = entries
    }

    /// Return the most relevant entries for a query, best first.
    func retrieve(_ query: String, limit: Int = 4) -> [RetrievedDoc] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [] }

        let queryVector = embedding?.vector(for: trimmed.lowercased())
        let queryTokens = Self.tokens(trimmed)

        let ranked = entries.map { entry -> RetrievedDoc in
            let semantic = semanticScore(query: queryVector, entry: entry)
            let lexical = lexicalScore(queryTokens: queryTokens, entry: entry)
            // Blend; lean on lexical when embeddings are unavailable.
            let score = queryVector == nil ? lexical : (0.65 * semantic + 0.35 * lexical)
            return RetrievedDoc(entry: entry, score: score)
        }

        return ranked
            .filter { $0.score > 0.01 }
            .sorted { $0.score > $1.score }
            .prefix(limit)
            .map { $0 }
    }

    // MARK: Scoring

    private func semanticScore(query: [Double]?, entry: DocEntry) -> Double {
        guard let query, let vector = vector(for: entry) else { return 0 }
        return max(0, Self.cosine(query, vector))
    }

    private func lexicalScore(queryTokens: Set<String>, entry: DocEntry) -> Double {
        guard !queryTokens.isEmpty else { return 0 }
        let entryTokens = Self.tokens(entry.embeddingText)
        guard !entryTokens.isEmpty else { return 0 }
        let overlap = queryTokens.intersection(entryTokens).count
        return Double(overlap) / Double(queryTokens.count)
    }

    private func vector(for entry: DocEntry) -> [Double]? {
        lock.lock(); defer { lock.unlock() }
        if let cached = vectorCache[entry.symbol] { return cached }
        guard let vector = embedding?.vector(for: entry.embeddingText.lowercased()) else { return nil }
        vectorCache[entry.symbol] = vector
        return vector
    }

    // MARK: Helpers

    private static func cosine(_ a: [Double], _ b: [Double]) -> Double {
        guard a.count == b.count else { return 0 }
        var dot = 0.0, na = 0.0, nb = 0.0
        for i in a.indices {
            dot += a[i] * b[i]; na += a[i] * a[i]; nb += b[i] * b[i]
        }
        guard na > 0, nb > 0 else { return 0 }
        return dot / (na.squareRoot() * nb.squareRoot())
    }

    private static func tokens(_ text: String) -> Set<String> {
        var result = Set<String>()
        let tokenizer = NLTokenizer(unit: .word)
        let lower = text.lowercased()
        tokenizer.string = lower
        tokenizer.enumerateTokens(in: lower.startIndex..<lower.endIndex) { range, _ in
            let token = String(lower[range])
            if token.count >= 3 { result.insert(token) }
            return true
        }
        return result
    }
}
