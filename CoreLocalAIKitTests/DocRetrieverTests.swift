//
//  DocRetrieverTests.swift
//  CoreLocalAIKitTests
//
//  Tests on-device documentation retrieval (the "R" in RAG).
//

import Testing
@testable import CoreLocalAIKit

struct DocRetrieverTests {

    private let retriever = DocRetriever()

    @Test func retrievesRelevantSymbolForToggle() throws {
        let results = retriever.retrieve("an on off switch control")
        #expect(!results.isEmpty)
        let symbols = results.map(\.entry.symbol)
        #expect(symbols.contains("Toggle"))
    }

    @Test func retrievesChartForGraphQuery() throws {
        let results = retriever.retrieve("show a bar graph of sales data")
        #expect(results.map(\.entry.symbol).contains("Chart"))
    }

    @Test func resultsAreSortedByScore() throws {
        let results = retriever.retrieve("navigation stack with pushed detail views")
        #expect(results.count >= 2)
        for i in 1..<results.count {
            #expect(results[i - 1].score >= results[i].score)
        }
    }

    @Test func emptyQueryReturnsNothing() {
        #expect(retriever.retrieve("   ").isEmpty)
    }
}
