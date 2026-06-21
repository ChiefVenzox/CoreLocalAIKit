//
//  SummaryExtractor.swift
//  CoreLocalAIKit
//
//  Produces a short natural-language summary of the input. For Swift source it
//  describes the declared symbols; for free text it returns the leading
//  sentences. Fully on-device and dependency-free.
//

import Foundation
import NaturalLanguage

public struct SummaryExtractor: Sendable {

    public init() {}

    public func summary(for input: String, signals: TextAnalyzer.Signals) -> String {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return "No content to summarize." }

        if signals.isLikelySwift {
            return swiftSummary(for: input, signals: signals)
        } else {
            return proseSummary(for: trimmed)
        }
    }

    // MARK: Swift

    private func swiftSummary(for input: String, signals: TextAnalyzer.Signals) -> String {
        let counts = declarationCounts(in: input)
        var parts: [String] = []

        if counts.types > 0 {
            parts.append("\(counts.types) type\(counts.types == 1 ? "" : "s")")
        }
        if counts.functions > 0 {
            parts.append("\(counts.functions) function\(counts.functions == 1 ? "" : "s")")
        }
        if counts.protocols > 0 {
            parts.append("\(counts.protocols) protocol\(counts.protocols == 1 ? "" : "s")")
        }

        let declarationPart = parts.isEmpty
            ? "a Swift snippet"
            : "Swift source declaring " + parts.joined(separator: ", ")

        let topicPart: String
        if signals.matchedKeywords.isEmpty {
            topicPart = ""
        } else {
            let topics = signals.matchedKeywords.sorted().prefix(3).joined(separator: ", ")
            topicPart = " Focused on \(topics)."
        }

        return "\(declarationPart.capitalizedFirst) across \(signals.lineCount) line"
            + "\(signals.lineCount == 1 ? "" : "s").\(topicPart)"
    }

    private struct DeclarationCounts { var types = 0; var functions = 0; var protocols = 0 }

    private func declarationCounts(in input: String) -> DeclarationCounts {
        var counts = DeclarationCounts()
        for rawLine in input.split(separator: "\n") {
            let line = rawLine.trimmingCharacters(in: .whitespaces)
            if line.hasPrefix("func ") || line.contains(" func ") { counts.functions += 1 }
            if line.hasPrefix("protocol ") || line.contains(" protocol ") { counts.protocols += 1 }
            else if line.hasPrefix("struct ") || line.contains(" struct ")
                || line.hasPrefix("class ") || line.contains(" class ")
                || line.hasPrefix("enum ") || line.contains(" enum ") {
                counts.types += 1
            }
        }
        return counts
    }

    // MARK: Prose

    private func proseSummary(for text: String) -> String {
        // Use NaturalLanguage to split on real sentence boundaries (handles
        // abbreviations and punctuation better than a naive character split).
        let normalized = text.replacingOccurrences(of: "\n", with: " ")
        let tokenizer = NLTokenizer(unit: .sentence)
        tokenizer.string = normalized

        var sentences: [String] = []
        tokenizer.enumerateTokens(in: normalized.startIndex..<normalized.endIndex) { range, _ in
            let sentence = normalized[range].trimmingCharacters(in: .whitespaces)
            if !sentence.isEmpty { sentences.append(sentence) }
            return sentences.count < 2 // we only need the first couple
        }

        let lead = sentences.prefix(2).joined(separator: " ")
        let summary = lead.isEmpty ? normalized : lead
        return String(summary.prefix(240))
    }
}

private extension String {
    var capitalizedFirst: String {
        guard let first else { return self }
        return first.uppercased() + dropFirst()
    }
}
