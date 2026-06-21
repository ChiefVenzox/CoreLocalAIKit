//
//  CoreMLProvider.swift
//  CoreLocalAIKit
//
//  Real, fully on-device "Core ML" backend. It runs a compiled Core ML text
//  classifier (`SwiftCodeClassifier.mlmodel`) to categorize the input, then
//  reuses the existing on-device extractors (summary, tags, suggestions) and
//  Apple's NaturalLanguage (language + sentiment) to fill out the result.
//
//  The whole Core ML path is wrapped in `#if canImport(CoreML)` and gated on
//  the generated model class being present, so the app still builds and runs
//  even if the model is removed from the target — it just reports as
//  unavailable, exactly like the Core AI backend does.
//
//  The model was produced offline with coremltools (DictVectorizer +
//  multinomial logistic regression over token counts). No network, no SDKs.
//

import Foundation
#if canImport(CoreML)
import CoreML
#endif

public struct CoreMLProvider: LocalAIModel {

    // Supporting on-device analyzers, shared with the Mock backend. The Core ML
    // model owns the headline *category*; these enrich the rest of the result.
    private let analyzer = TextAnalyzer()
    private let tagExtractor = TagExtractor()
    private let summaryExtractor = SummaryExtractor()

    public init() {}

    public func analyze(_ input: String) async throws -> LocalAIResult {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw LocalAIError.emptyInput }

        #if canImport(CoreML)
        guard let classifier = CoreMLModelStore.shared.classifier else {
            throw LocalAIError.modelUnavailable(
                mode: .coreML,
                reason: CoreMLModelStore.shared.loadErrorReason
                    ?? "The Core ML model could not be loaded."
            )
        }

        // Tokenize identically to the Python training pipeline: lowercase, then
        // runs of [a-z0-9_]. The model is a bag-of-words classifier, so only the
        // token *counts* matter; unknown tokens are ignored by the DictVectorizer.
        let tokenCounts = Self.tokenCounts(for: input)
        guard !tokenCounts.isEmpty else {
            throw LocalAIError.malformedResponse
        }

        let prediction: SwiftCodeClassifierOutput
        do {
            prediction = try classifier.prediction(tokens: tokenCounts)
        } catch {
            throw LocalAIError.modelUnavailable(mode: .coreML, reason: error.localizedDescription)
        }

        let category = prediction.category
        let confidence = prediction.classProbability[category] ?? 0

        // Supporting on-device signals (no network).
        let signals = analyzer.makeSignals(for: input)
        let baseSummary = summaryExtractor.summary(for: input, signals: signals)
        let confidencePct = Int((confidence * 100).rounded())
        let summary = "Core ML classified this as “\(category)” "
            + "(\(confidencePct)% confidence). \(baseSummary)"

        // Lead with the model's category, then add keyword tags (deduped).
        var tags = [category]
        for tag in tagExtractor.tags(for: input, signals: signals) where !tags.contains(tag) {
            tags.append(tag)
        }

        return LocalAIResult(
            summary: summary,
            category: category,
            tags: tags,
            suggestions: analyzer.suggestions(for: input, signals: signals),
            producedBy: .coreML,
            detectedLanguage: signals.dominantLanguage,
            sentiment: signals.sentiment
        )
        #else
        throw LocalAIError.providerUnavailable(.coreML)
        #endif
    }

    // MARK: Tokenization (must match train_model.py exactly)

    /// Lowercased runs of [a-z0-9_], counted. Mirrors the Python `counts()`.
    static func tokenCounts(for input: String) -> [String: Double] {
        var counts: [String: Double] = [:]
        var current = ""
        for scalar in input.lowercased().unicodeScalars {
            if Self.isTokenScalar(scalar) {
                current.unicodeScalars.append(scalar)
            } else if !current.isEmpty {
                counts[current, default: 0] += 1
                current = ""
            }
        }
        if !current.isEmpty { counts[current, default: 0] += 1 }
        return counts
    }

    private static func isTokenScalar(_ s: Unicode.Scalar) -> Bool {
        (s >= "a" && s <= "z") || (s >= "0" && s <= "9") || s == "_"
    }

    // MARK: Settings UI helpers (mirror CoreAIProvider)

    /// A short, synchronous availability summary for the Settings UI.
    public static func availabilityDescription() -> String {
        #if canImport(CoreML)
        if CoreMLModelStore.shared.classifier != nil {
            return "Ready — on-device Core ML classifier loaded."
        }
        return CoreMLModelStore.shared.loadErrorReason
            ?? "The Core ML model is not bundled in this build."
        #else
        return "Not built against the Core ML SDK."
        #endif
    }

    /// Whether a run is expected to succeed right now.
    public static var isReady: Bool {
        #if canImport(CoreML)
        return CoreMLModelStore.shared.classifier != nil
        #else
        return false
        #endif
    }

    public static var capability: ModelCapability {
        #if canImport(CoreML)
        if isReady {
            return ModelCapability(
                mode: .coreML,
                title: "Core ML",
                badge: "Bundled",
                summary: "Compiled Swift classifier running on-device.",
                detail: availabilityDescription(),
                status: .ready,
                systemImage: "cpu"
            )
        }
        return ModelCapability(
            mode: .coreML,
            title: "Core ML",
            badge: "Bundled",
            summary: "Compiled Swift classifier running on-device.",
            detail: availabilityDescription(),
            status: .attention,
            systemImage: "cpu",
            setupHint: "Confirm SwiftCodeClassifier.mlmodel is included in the app target."
        )
        #else
        return ModelCapability(
            mode: .coreML,
            title: "Core ML",
            badge: "SDK missing",
            summary: "Compiled Swift classifier running on-device.",
            detail: "This build was not compiled with the Core ML SDK.",
            status: .unavailable,
            systemImage: "cpu",
            setupHint: "Build with an Apple SDK that includes Core ML."
        )
        #endif
    }
}

#if canImport(CoreML)

/// Loads and caches the compiled Core ML model once. `MLModel` is safe for
/// concurrent predictions, so a shared instance is fine.
final class CoreMLModelStore: @unchecked Sendable {

    static let shared = CoreMLModelStore()

    let classifier: SwiftCodeClassifier?
    let loadErrorReason: String?

    private init() {
        do {
            let config = MLModelConfiguration()
            config.computeUnits = .all
            classifier = try SwiftCodeClassifier(configuration: config)
            loadErrorReason = nil
        } catch {
            classifier = nil
            loadErrorReason = "Failed to load SwiftCodeClassifier: \(error.localizedDescription)"
        }
    }
}

#endif
