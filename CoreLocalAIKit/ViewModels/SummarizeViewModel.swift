//
//  SummarizeViewModel.swift
//  CoreLocalAIKit
//
//  Drives the Summarize screen: pasted text → a short TL;DR plus key points,
//  produced entirely on-device by the same SummaryExtractor / TextAnalyzer the
//  rest of the app uses. The detail segment (Brief / Standard / Detailed) tunes
//  how many key points are surfaced.
//

import Foundation
import Combine
import NaturalLanguage

/// How condensed the summary should be.
public enum SummaryDetail: String, CaseIterable, Identifiable, Hashable, Sendable {
    case brief, standard, detailed

    public var id: String { rawValue }
    public var label: String {
        switch self {
        case .brief:    return "Brief"
        case .standard: return "Standard"
        case .detailed: return "Detailed"
        }
    }
    /// Number of key points to surface.
    var pointCount: Int {
        switch self {
        case .brief:    return 2
        case .standard: return 4
        case .detailed: return 6
        }
    }
}

@MainActor
public final class SummarizeViewModel: ObservableObject {

    @Published public var source: String {
        didSet { recompute() }
    }
    @Published public var detail: SummaryDetail = .standard {
        didSet { recompute() }
    }
    @Published public private(set) var tldr: String = ""
    @Published public private(set) var keyPoints: [String] = []

    private let analyzer = TextAnalyzer()
    private let summarizer = SummaryExtractor()

    public init() {
        source = Self.sampleSource
        recompute()
    }

    // MARK: Stats

    public var sourceWordCount: Int { Self.wordCount(source) }
    public var summaryWordCount: Int {
        Self.wordCount(tldr) + keyPoints.reduce(0) { $0 + Self.wordCount($1) }
    }
    public var reductionPercent: Int {
        let from = sourceWordCount
        guard from > 0 else { return 0 }
        let reduced = max(0, from - summaryWordCount)
        return Int((Double(reduced) / Double(from) * 100).rounded())
    }

    // MARK: Compute

    public func recompute() {
        let trimmed = source.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { tldr = ""; keyPoints = []; return }
        let signals = analyzer.makeSignals(for: source)
        tldr = summarizer.summary(for: source, signals: signals)
        keyPoints = Self.keyPoints(from: source, limit: detail.pointCount)
    }

    // MARK: Helpers

    private static func wordCount(_ text: String) -> Int {
        text.split { $0 == " " || $0 == "\n" || $0 == "\t" }.count
    }

    /// Pull the leading, most substantial sentences as key points.
    private static func keyPoints(from text: String, limit: Int) -> [String] {
        let normalized = text.replacingOccurrences(of: "\n", with: " ")
        let tokenizer = NLTokenizer(unit: .sentence)
        tokenizer.string = normalized
        var sentences: [String] = []
        tokenizer.enumerateTokens(in: normalized.startIndex..<normalized.endIndex) { range, _ in
            let sentence = normalized[range].trimmingCharacters(in: .whitespaces)
            if sentence.count > 24 { sentences.append(sentence) }
            return true
        }
        return Array(sentences.prefix(limit))
    }

    private static let sampleSource = """
    SwiftData is Apple's modern persistence framework introduced at WWDC23, designed to \
    work seamlessly with Swift and SwiftUI. It builds on top of Core Data's proven storage \
    engine but exposes a far simpler, declarative API surface.

    At the heart of SwiftData is the @Model macro. Annotating a class with @Model turns \
    ordinary stored properties into persisted attributes, and Swift relationships into \
    managed relationships, without any of the boilerplate that Core Data traditionally \
    required.

    Fetching data is handled by the @Query property wrapper. Unlike fetch requests, a query \
    declared in a SwiftUI view automatically re-runs and updates the UI whenever the \
    underlying store changes, keeping views and data perfectly in sync.

    Migrations are described in code with VersionedSchema and SchemaMigrationPlan, so schema \
    evolution lives alongside the models instead of in a separate visual editor.
    """
}
