//
//  TextAnalyzer.swift
//  CoreLocalAIKit
//
//  Lightweight, fully on-device heuristics that classify an input and surface
//  improvement hints. This is deliberately rule-based so the first version works
//  with zero models and zero network — a real Core ML classifier can replace the
//  `category(for:)` logic later without touching the rest of the app.
//

import Foundation

/// Classifies input and derives developer-facing suggestions.
public struct TextAnalyzer: Sendable {

    private let nl = NaturalLanguageService()

    public init() {}

    // MARK: Signals

    /// A small bag of signals extracted once and reused by the extractors.
    public struct Signals: Sendable {
        public var isLikelySwift: Bool
        public var lineCount: Int
        public var characterCount: Int
        public var lowercased: String
        public var matchedKeywords: Set<String>
        /// Dominant natural language (localized name), via NaturalLanguage.
        public var dominantLanguage: String?
        /// Sentiment in [-1, 1] for prose input, via NaturalLanguage.
        public var sentiment: Double?
        /// Significant keywords extracted by NaturalLanguage (nouns + entities).
        public var nlKeywords: [String]
    }

    /// Keyword → canonical tag/topic. Lowercased keys, matched as substrings.
    static let keywordTopics: [String: String] = [
        "swiftui": "SwiftUI",
        "some view": "SwiftUI",
        "uikit": "UIKit",
        "appkit": "AppKit",
        "async": "Concurrency",
        "await": "Concurrency",
        "actor": "Concurrency",
        "task {": "Concurrency",
        "combine": "Combine",
        "publisher": "Combine",
        "urlsession": "Networking",
        "urlrequest": "Networking",
        "codable": "Codable",
        "decodable": "Codable",
        "encodable": "Codable",
        "json": "JSON",
        "coredata": "Core Data",
        "nsmanagedobject": "Core Data",
        "swiftdata": "SwiftData",
        "@model": "SwiftData",
        "coreml": "Core ML",
        "mlmodel": "Core ML",
        "xctest": "Testing",
        "#expect": "Testing",
        "@observable": "Observation",
        "observableobject": "MVVM",
        "@published": "MVVM",
        "@state": "State",
        "@binding": "State",
        "guard": "Control Flow",
        "closure": "Closures",
        "generic": "Generics",
        "protocol": "Protocols",
        "extension": "Extensions",
        "enum": "Enums",
        "struct": "Value Types",
        "class": "Reference Types"
    ]

    static let swiftTokens = [
        "func ", "struct ", "class ", "enum ", "protocol ", "import ",
        "let ", "var ", "guard ", "-> ", "some View", "@State", "extension "
    ]

    // MARK: API

    public func makeSignals(for input: String) -> Signals {
        let lower = input.lowercased()
        let lines = input.split(separator: "\n", omittingEmptySubsequences: false)
        let swiftHits = Self.swiftTokens.reduce(into: 0) { count, token in
            if input.contains(token) { count += 1 }
        }

        var matched = Set<String>()
        for (keyword, topic) in Self.keywordTopics where lower.contains(keyword) {
            matched.insert(topic)
        }

        let isSwift = swiftHits >= 2

        // On-device NaturalLanguage pass. Sentiment is only meaningful for prose.
        let language = nl.dominantLanguage(for: input)
        let sentiment = isSwift ? nil : nl.sentiment(for: input)
        let keywords = nl.keywords(for: input, limit: 8)

        return Signals(
            isLikelySwift: isSwift,
            lineCount: lines.count,
            characterCount: input.count,
            lowercased: lower,
            matchedKeywords: matched,
            dominantLanguage: language,
            sentiment: sentiment,
            nlKeywords: keywords
        )
    }

    /// A single high-level classification.
    public func category(for input: String, signals: Signals) -> String {
        if !signals.isLikelySwift {
            return "Notes / Free Text"
        }
        if signals.matchedKeywords.contains("SwiftUI") {
            return "SwiftUI View"
        }
        if signals.matchedKeywords.contains("Networking") {
            return "Networking"
        }
        if signals.matchedKeywords.contains("MVVM") || signals.matchedKeywords.contains("Observation") {
            return "View Model / State"
        }
        if signals.matchedKeywords.contains("Concurrency") {
            return "Concurrency"
        }
        if signals.matchedKeywords.contains("Testing") {
            return "Unit Tests"
        }
        if input.contains("protocol ") {
            return "Protocol Definition"
        }
        return "Swift Source"
    }

    /// Actionable, opinionated improvement hints. Empty when nothing stands out.
    public func suggestions(for input: String, signals: Signals) -> [String] {
        var hints: [String] = []
        let lower = signals.lowercased

        if signals.isLikelySwift {
            if lower.contains("force") || input.contains("!") && input.contains("as!") {
                hints.append("Avoid force casts (`as!`) — prefer `as?` with safe unwrapping.")
            }
            if input.contains("print(") {
                hints.append("Replace `print` debugging with a Logger / os_log for production code.")
            }
            if lower.contains("urlsession") && !lower.contains("async") && !lower.contains("await") {
                hints.append("Consider the async/await `URLSession.data(for:)` API over completion handlers.")
            }
            if lower.contains("class ") && !lower.contains("final ") {
                hints.append("Mark classes `final` unless they are designed for subclassing.")
            }
            if signals.matchedKeywords.contains("SwiftUI") && lower.contains("foreach") && !lower.contains("id:") {
                hints.append("Give `ForEach` a stable `id:` (or make the element `Identifiable`).")
            }
            if signals.lineCount > 60 {
                hints.append("This file is long — consider splitting responsibilities into smaller types.")
            }
            if !input.contains("//") && signals.lineCount > 15 {
                hints.append("Add a brief comment explaining the intent of the non-obvious sections.")
            }
        } else {
            if signals.characterCount > 0 {
                hints.append("Tip: paste Swift source to unlock code-aware tags and suggestions.")
            }
        }

        return hints
    }
}
