//
//  EngineTests.swift
//  CoreLocalAIKitTests
//
//  Unit tests for the on-device analysis engine and provider routing.
//

import Testing
@testable import CoreLocalAIKit

struct EngineTests {

    @Test func mockAnalyzesSwiftCode() async throws {
        let provider = MockProvider()
        let code = """
        import SwiftUI
        struct MyView: View {
            var body: some View { Text("hi") }
        }
        """
        let result = try await provider.analyze(code)

        #expect(!result.summary.isEmpty)
        #expect(result.tags.contains("Swift"))
        #expect(result.producedBy == .mock)
        #expect(result.category == "SwiftUI View")
    }

    @Test func emptyInputThrows() async {
        let provider = MockProvider()
        await #expect(throws: LocalAIError.emptyInput) {
            _ = try await provider.analyze("   \n  ")
        }
    }

    @Test func engineRoutesToCoreML() async throws {
        let engine = LocalAIEngine(mode: .coreML)
        let code = """
        import SwiftUI
        struct MyView: View {
            var body: some View { Text("hi") }
        }
        """
        let result = try await engine.analyze(code)
        #expect(result.producedBy == .coreML)
        #expect(!result.category.isEmpty)
    }

    @Test func engineDefaultsToMock() async throws {
        let engine = LocalAIEngine()
        let result = try await engine.analyze("func foo() {}\nstruct A {}\nlet x = 1")
        #expect(result.producedBy == .mock)
    }

    @Test func engineFallsBackWhenCoreAIIsUnavailable() async throws {
        let engine = LocalAIEngine(
            mode: .coreAI,
            mock: StaticProvider(mode: .mock),
            coreML: StaticProvider(mode: .coreML),
            coreAI: UnavailableProvider(mode: .coreAI)
        )

        let result = try await engine.analyze("func foo() {}\nstruct A {}\nlet x = 1")

        #expect(result.producedBy == .coreML)
        #expect(result.tags.contains("Fallback"))
        #expect(result.suggestions.first?.contains("Core AI could not run") == true)
    }

    @Test func markdownExportContainsSections() {
        let result = LocalAIResult(
            summary: "A view.",
            category: "SwiftUI View",
            tags: ["Swift", "SwiftUI"],
            suggestions: ["Mark the class final."]
        )
        let markdown = result.markdownExport()
        #expect(markdown.contains("## Summary"))
        #expect(markdown.contains("SwiftUI View"))
        #expect(markdown.contains("- Mark the class final."))
    }
}

private struct StaticProvider: LocalAIModel {
    let mode: ModelMode

    func analyze(_ input: String) async throws -> LocalAIResult {
        LocalAIResult(
            summary: "Static analysis",
            category: "Swift Source",
            tags: ["Swift"],
            suggestions: ["Static suggestion"],
            producedBy: mode
        )
    }
}

private struct UnavailableProvider: LocalAIModel {
    let mode: ModelMode

    func analyze(_ input: String) async throws -> LocalAIResult {
        throw LocalAIError.modelUnavailable(mode: mode, reason: "Not ready")
    }
}
