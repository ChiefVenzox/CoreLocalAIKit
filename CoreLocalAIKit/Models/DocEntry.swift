//
//  DocEntry.swift
//  CoreLocalAIKit
//
//  One entry in the on-device Apple documentation knowledge base used for RAG.
//  Each entry is grounded in a real developer.apple.com reference page.
//

import Foundation

public struct DocEntry: Identifiable, Hashable, Codable, Sendable {
    public var id: String { symbol }

    /// The API symbol, e.g. "Button", "NavigationStack".
    public var symbol: String
    /// Owning framework, e.g. "SwiftUI", "Charts".
    public var framework: String
    /// A short, doc-grounded summary.
    public var summary: String
    /// Commonly used modifiers / members.
    public var members: [String]
    /// A minimal example snippet.
    public var snippet: String
    /// The developer.apple.com URL.
    public var url: String
    /// Extra search keywords.
    public var keywords: [String]

    public init(symbol: String, framework: String, summary: String,
                members: [String] = [], snippet: String = "", url: String,
                keywords: [String] = []) {
        self.symbol = symbol
        self.framework = framework
        self.summary = summary
        self.members = members
        self.snippet = snippet
        self.url = url
        self.keywords = keywords
    }

    /// The text used to build a semantic embedding for this entry.
    var embeddingText: String {
        ([symbol, framework, summary] + members + keywords).joined(separator: " ")
    }
}

/// A documentation entry ranked against a query, with its relevance score.
public struct RetrievedDoc: Identifiable, Hashable, Sendable {
    public var id: String { entry.id }
    public let entry: DocEntry
    public let score: Double
}
