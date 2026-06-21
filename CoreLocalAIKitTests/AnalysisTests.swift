//
//  AnalysisTests.swift
//  CoreLocalAIKitTests
//
//  Tests for the heuristic + NaturalLanguage analysis primitives.
//

import Testing
@testable import CoreLocalAIKit

struct AnalysisTests {

    private let analyzer = TextAnalyzer()

    @Test func detectsSwiftUIView() {
        let code = """
        import SwiftUI
        struct V: View { var body: some View { Text("x") } }
        """
        let signals = analyzer.makeSignals(for: code)
        #expect(signals.isLikelySwift)
        #expect(analyzer.category(for: code, signals: signals) == "SwiftUI View")
    }

    @Test func flagsForceCast() {
        let code = """
        func a() {}
        struct S {}
        let x = foo as! Bar
        """
        let signals = analyzer.makeSignals(for: code)
        let hints = analyzer.suggestions(for: code, signals: signals)
        #expect(hints.contains { $0.localizedCaseInsensitiveContains("force cast") })
    }

    @Test func classifiesProseAsNotes() {
        let text = "Remember to refactor the onboarding flow before the next release."
        let signals = analyzer.makeSignals(for: text)
        #expect(!signals.isLikelySwift)
        #expect(analyzer.category(for: text, signals: signals) == "Notes / Free Text")
    }

    @Test func tagsLeadWithSwiftForCode() {
        let extractor = TagExtractor()
        let code = "import SwiftUI\nstruct A: View { var body: some View { Text(\"x\") } }\nfunc f() {}"
        let signals = analyzer.makeSignals(for: code)
        let tags = extractor.tags(for: code, signals: signals)
        #expect(tags.first == "Swift")
    }
}

struct NaturalLanguageTests {

    private let nl = NaturalLanguageService()

    @Test func detectsEnglish() {
        let language = nl.dominantLanguage(for: "The quick brown fox jumps over the lazy dog today.")
        #expect(language != nil)
    }

    @Test func extractsKeywordsFromProse() {
        let keywords = nl.keywords(
            for: "The networking layer handles authentication and caching for the database service."
        )
        #expect(!keywords.isEmpty)
    }

    @Test func emptyTextYieldsNoKeywords() {
        #expect(nl.keywords(for: "").isEmpty)
    }
}
