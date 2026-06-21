//
//  TagExtractor.swift
//  CoreLocalAIKit
//
//  Derives a deduplicated, ranked set of keyword tags from the analyzer signals.
//  Pure and synchronous so it is trivial to unit-test and to swap for an ML
//  keyword extractor later.
//

import Foundation

public struct TagExtractor: Sendable {

    public init() {}

    /// Produce up to `limit` tags, ordered by relevance.
    ///
    /// For code, framework/topic signals lead; for prose, the NaturalLanguage
    /// keywords lead. The two sources are then merged and de-duplicated.
    public func tags(for input: String, signals: TextAnalyzer.Signals, limit: Int = 8) -> [String] {
        var ordered: [String] = []

        func append(_ tag: String) {
            let trimmed = tag.trimmingCharacters(in: .whitespaces)
            guard !trimmed.isEmpty else { return }
            if !ordered.contains(where: { $0.caseInsensitiveCompare(trimmed) == .orderedSame }) {
                ordered.append(trimmed)
            }
        }

        if signals.isLikelySwift {
            // 1. A coarse language tag.
            append("Swift")
            // 2. Topics detected from framework keywords carry the most signal.
            for topic in signals.matchedKeywords.sorted() { append(topic) }
            // 3. NaturalLanguage keywords (often from comments / identifiers).
            for keyword in signals.nlKeywords { append(keyword) }
            // 4. A size hint is handy in a developer panel.
            append(signals.lineCount > 60 ? "Large File" : "Snippet")
        } else {
            // Prose: lead with NaturalLanguage keywords, then any topic hits.
            for keyword in signals.nlKeywords { append(keyword) }
            for topic in signals.matchedKeywords.sorted() { append(topic) }
        }

        return Array(ordered.prefix(limit))
    }
}
