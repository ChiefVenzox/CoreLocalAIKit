//
//  NaturalLanguageService.swift
//  CoreLocalAIKit
//
//  Real on-device NLP built on Apple's NaturalLanguage framework. No network,
//  no models to download — this ships with the OS. It powers keyword
//  extraction, language detection, and sentiment for the default engine.
//

import Foundation
import NaturalLanguage

public struct NaturalLanguageService: Sendable {

    public init() {}

    // MARK: Language

    /// Best-guess dominant natural language as a localized name (e.g. "English").
    public func dominantLanguage(for text: String) -> String? {
        let recognizer = NLLanguageRecognizer()
        recognizer.processString(text)
        guard let language = recognizer.dominantLanguage, language != .undetermined else {
            return nil
        }
        let code = language.rawValue
        return Locale.current.localizedString(forIdentifier: code)?.capitalized ?? code
    }

    // MARK: Sentiment

    /// Sentiment score in [-1, 1]; `nil` when the text is too short/unscored.
    public func sentiment(for text: String) -> Double? {
        let tagger = NLTagger(tagSchemes: [.sentimentScore])
        tagger.string = text
        let (tag, _) = tagger.tag(at: text.startIndex, unit: .paragraph, scheme: .sentimentScore)
        guard let raw = tag?.rawValue, let score = Double(raw) else { return nil }
        return score
    }

    // MARK: Keywords

    /// Frequency-ranked keywords: significant nouns + named entities, lemmatized
    /// and stop-word filtered. Great for tagging notes, comments, and prose.
    public func keywords(for text: String, limit: Int = 8) -> [String] {
        guard !text.isEmpty else { return [] }

        var counts: [String: Int] = [:]
        var displayForms: [String: String] = [:]

        let tagger = NLTagger(tagSchemes: [.lexicalClass, .nameType, .lemma])
        tagger.string = text
        let options: NLTagger.Options = [.omitWhitespace, .omitPunctuation, .omitOther, .joinNames]
        let range = text.startIndex..<text.endIndex

        tagger.enumerateTags(in: range, unit: .word, scheme: .lexicalClass, options: options) { tag, tokenRange in
            let token = String(text[tokenRange])
            let lower = token.lowercased()

            // Keep nouns and proper nouns; named entities are added below.
            let isNoun = tag == .noun || tag == .otherWord
            guard isNoun else { return true }
            guard token.count >= 3, !Self.stopWords.contains(lower) else { return true }
            guard token.first?.isLetter == true else { return true }

            // Prefer the lemma (singular/base form) as the canonical key.
            let (lemmaTag, _) = tagger.tag(at: tokenRange.lowerBound, unit: .word, scheme: .lemma)
            let key = (lemmaTag?.rawValue.lowercased()).flatMap { $0.isEmpty ? nil : $0 } ?? lower

            counts[key, default: 0] += 1
            if displayForms[key] == nil { displayForms[key] = token }
            return true
        }

        // Named entities (people, places, organizations) are strong tags.
        tagger.enumerateTags(in: range, unit: .word, scheme: .nameType, options: options) { tag, tokenRange in
            guard let tag, [.personalName, .placeName, .organizationName].contains(tag) else { return true }
            let token = String(text[tokenRange])
            let key = token.lowercased()
            counts[key, default: 0] += 2 // weight entities higher
            displayForms[key] = token
            return true
        }

        return counts
            .sorted { lhs, rhs in
                lhs.value == rhs.value ? lhs.key < rhs.key : lhs.value > rhs.value
            }
            .prefix(limit)
            .compactMap { displayForms[$0.key]?.capitalizedFirstWord }
    }

    // A compact English stop-word list; keeps tags meaningful.
    static let stopWords: Set<String> = [
        "the", "and", "for", "that", "this", "with", "you", "your", "are", "was",
        "but", "not", "have", "has", "had", "they", "them", "from", "what", "when",
        "where", "which", "while", "into", "than", "then", "there", "their", "would",
        "could", "should", "about", "above", "after", "again", "also", "any", "because",
        "been", "being", "both", "does", "doing", "down", "each", "few", "more", "most",
        "other", "some", "such", "only", "own", "same", "too", "very", "just", "over"
    ]
}

private extension String {
    /// Capitalize the first letter only, preserving acronyms like "URL".
    var capitalizedFirstWord: String {
        guard let first else { return self }
        if self == uppercased() { return self }            // ALLCAPS → leave as-is
        return first.uppercased() + dropFirst()
    }
}
