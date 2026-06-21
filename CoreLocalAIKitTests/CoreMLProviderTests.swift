//
//  CoreMLProviderTests.swift
//  CoreLocalAIKitTests
//
//  Tests for the on-device Core ML backend: tokenization parity with the
//  training pipeline, availability, and real classification of representative
//  Swift snippets.
//

import Testing
@testable import CoreLocalAIKit

struct CoreMLProviderTests {

    /// The label space the bundled classifier was trained on.
    static let knownCategories: Set<String> = [
        "SwiftUI View", "Networking", "View Model / State", "Concurrency",
        "Unit Tests", "Protocol Definition", "Swift Source", "Notes / Free Text"
    ]

    // MARK: Tokenization parity (must match train_model.py `counts()`)

    @Test func tokenizationMatchesTrainingPipeline() {
        let counts = CoreMLProvider.tokenCounts(for: "let x = x + Foo_Bar; print(x)")
        // Lowercased runs of [a-z0-9_]; punctuation/operators are separators.
        #expect(counts["x"] == 3)
        #expect(counts["let"] == 1)
        #expect(counts["foo_bar"] == 1)   // underscore kept, lowercased
        #expect(counts["print"] == 1)
        #expect(counts["="] == nil)       // operators dropped
    }

    @Test func tokenizationIsCaseInsensitive() {
        let counts = CoreMLProvider.tokenCounts(for: "URLSession URLSession urlsession")
        #expect(counts["urlsession"] == 3)
    }

    // MARK: Availability

    @Test func modelIsBundledAndReady() {
        // The compiled SwiftCodeClassifier should load from the app bundle.
        #expect(CoreMLProvider.isReady)
    }

    // MARK: Behaviour

    @Test func emptyInputThrows() async {
        let provider = CoreMLProvider()
        await #expect(throws: LocalAIError.emptyInput) {
            _ = try await provider.analyze("   \n  ")
        }
    }

    @Test func producesCoreMLResultWithKnownCategory() async throws {
        let provider = CoreMLProvider()
        let result = try await provider.analyze("""
        import SwiftUI
        struct ContentView: View {
            var body: some View { Text("Hello") }
        }
        """)
        #expect(result.producedBy == .coreML)
        #expect(Self.knownCategories.contains(result.category))
        #expect(!result.summary.isEmpty)
        #expect(result.tags.first == result.category) // model category leads tags
    }

    @Test func classifiesSwiftUIView() async throws {
        let provider = CoreMLProvider()
        let result = try await provider.analyze("""
        import SwiftUI
        struct WeatherView: View {
            @State private var city = ""
            var body: some View { TextField("City", text: $city).padding() }
        }
        """)
        #expect(result.category == "SwiftUI View")
    }

    @Test func classifiesNetworking() async throws {
        let provider = CoreMLProvider()
        let result = try await provider.analyze("""
        func download() async throws -> [Article] {
            let (data, _) = try await URLSession.shared.data(from: feedURL)
            return try JSONDecoder().decode([Article].self, from: data)
        }
        """)
        #expect(result.category == "Networking")
    }

    @Test func classifiesFreeTextNotes() async throws {
        let provider = CoreMLProvider()
        let result = try await provider.analyze(
            "Remember to follow up with the legal team about the updated terms before launch."
        )
        #expect(result.category == "Notes / Free Text")
    }
}
