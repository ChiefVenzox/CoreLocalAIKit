//
//  MockProvider.swift
//  CoreLocalAIKit
//
//  The default, fully working on-device provider for the first version. It wires
//  the three extractors together and shapes a `LocalAIResult`. No network, no
//  external SDKs — everything here runs locally.
//

import Foundation

public struct MockProvider: LocalAIModel {

    private let analyzer = TextAnalyzer()
    private let tagExtractor = TagExtractor()
    private let summaryExtractor = SummaryExtractor()

    public init() {}

    public func analyze(_ input: String) async throws -> LocalAIResult {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw LocalAIError.emptyInput }

        // Simulate a small amount of "model" work so the UI's loading state is
        // exercised. Cancellation-aware so the Run button stays responsive.
        try await Task.sleep(nanoseconds: 350_000_000)

        let signals = analyzer.makeSignals(for: input)

        return LocalAIResult(
            summary: summaryExtractor.summary(for: input, signals: signals),
            category: analyzer.category(for: input, signals: signals),
            tags: tagExtractor.tags(for: input, signals: signals),
            suggestions: analyzer.suggestions(for: input, signals: signals),
            producedBy: .mock,
            detectedLanguage: signals.dominantLanguage,
            sentiment: signals.sentiment
        )
    }
}
