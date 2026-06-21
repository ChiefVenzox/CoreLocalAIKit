//
//  CoreAIProvider.swift
//  CoreLocalAIKit
//
//  Real on-device "Core AI" backed by Apple's Foundation Models framework
//  (Apple Intelligence). Runs entirely on-device — no network, no API keys.
//
//  The whole Foundation Models path is wrapped in `#if canImport(FoundationModels)`
//  and `@available(macOS 26.0, *)`, so the app still builds and runs on SDKs or
//  OS versions where the framework is missing — it just reports as unavailable.
//

import Foundation
#if canImport(FoundationModels)
import FoundationModels
#endif

public struct CoreAIProvider: LocalAIModel {

    public init() {}

    public func analyze(_ input: String) async throws -> LocalAIResult {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw LocalAIError.emptyInput }

        #if canImport(FoundationModels)
        if #available(macOS 26.0, *) {
            return try await FoundationModelsRunner().analyze(input)
        } else {
            throw LocalAIError.modelUnavailable(mode: .coreAI, reason: "Requires macOS 26 or later.")
        }
        #else
        throw LocalAIError.providerUnavailable(.coreAI)
        #endif
    }

    /// A short, synchronous availability summary for the Settings UI.
    public static func availabilityDescription() -> String {
        #if canImport(FoundationModels)
        if #available(macOS 26.0, *) {
            return FoundationModelsRunner.availabilityDescription()
        } else {
            return "Requires macOS 26 or later."
        }
        #else
        return "Not built against the Foundation Models SDK."
        #endif
    }

    /// Whether a run is expected to succeed right now.
    public static var isReady: Bool {
        #if canImport(FoundationModels)
        if #available(macOS 26.0, *) { return FoundationModelsRunner.isReady }
        return false
        #else
        return false
        #endif
    }

    public static var capability: ModelCapability {
        #if canImport(FoundationModels)
        if #available(macOS 26.0, *) {
            return FoundationModelsRunner.capability()
        }
        return ModelCapability(
            mode: .coreAI,
            title: "Core AI",
            badge: "macOS 26",
            summary: "Apple Foundation Models through the system on-device model.",
            detail: "Requires macOS 26 or later.",
            status: .unavailable,
            systemImage: "sparkles",
            setupHint: "Run the app on macOS 26 or later to use Foundation Models.",
            isNewSystem: true
        )
        #else
        return ModelCapability(
            mode: .coreAI,
            title: "Core AI",
            badge: "SDK missing",
            summary: "Apple Foundation Models through the system on-device model.",
            detail: "This build was not compiled with the Foundation Models SDK.",
            status: .unavailable,
            systemImage: "sparkles",
            setupHint: "Build with an Apple SDK that includes Foundation Models.",
            isNewSystem: true
        )
        #endif
    }

    /// Opportunistically load the system model and cache stable prompt prefixes.
    public static func prewarm() {
        #if canImport(FoundationModels)
        if #available(macOS 26.0, *) {
            FoundationModelsRunner.prewarm()
        }
        #endif
    }

    /// Ask the on-device model to build a renderable UI tree for any request.
    /// This is what lets the panel generate (almost) any component with a
    /// guaranteed live preview: the model emits a `UINode` tree, never opaque
    /// code, so the interpreter can render it and the code writer can print it.
    public static func generateUITree(for request: String) async throws -> UINode {
        #if canImport(FoundationModels)
        if #available(macOS 26.0, *) {
            return try await FoundationModelsRunner().generateUITree(for: request)
        } else {
            throw LocalAIError.modelUnavailable(mode: .coreAI, reason: "Requires macOS 26 or later.")
        }
        #else
        throw LocalAIError.providerUnavailable(.coreAI)
        #endif
    }

    /// A grounded free-form chat turn: the model answers using the supplied
    /// documentation context (RAG). Used by the Chat section.
    public static func chat(prompt: String, instructions: String) async throws -> String {
        #if canImport(FoundationModels)
        if #available(macOS 26.0, *) {
            return try await FoundationModelsRunner().chat(prompt: prompt, instructions: instructions)
        } else {
            throw LocalAIError.modelUnavailable(mode: .coreAI, reason: "Requires macOS 26 or later.")
        }
        #else
        throw LocalAIError.providerUnavailable(.coreAI)
        #endif
    }
}

#if canImport(FoundationModels)

/// Isolates every Foundation Models symbol behind an OS availability gate.
@available(macOS 26.0, *)
struct FoundationModelsRunner {

    /// Structured output the model is guided to produce, mapped 1:1 to
    /// `LocalAIResult`. Guided generation guarantees the shape.
    @Generable
    struct Analysis {
        @Guide(description: "A concise one or two sentence summary of the input.")
        var summary: String

        @Guide(description: "A single short high-level category, e.g. 'SwiftUI View' or 'Networking'.")
        var category: String

        @Guide(description: "Three to six short keyword tags describing the input.")
        var tags: [String]

        @Guide(description: "Concrete, actionable improvement suggestions. May be empty if nothing stands out.")
        var suggestions: [String]
    }

    static let instructions = """
    You are a senior Swift engineer embedded in an Xcode assistant panel. \
    Given Swift code or developer notes, produce a short summary, a single \
    high-level category, a few relevant keyword tags, and concrete improvement \
    suggestions. Keep everything concise, technical, and actionable.
    """
    static let analysisPromptPrefix = "Analyze the following Swift code or developer notes:"

    func analyze(_ input: String) async throws -> LocalAIResult {
        let model = SystemLanguageModel.default
        guard model.isAvailable else {
            throw LocalAIError.modelUnavailable(mode: .coreAI, reason: Self.availabilityDescription())
        }

        let session = Self.makeSession(
            instructions: Self.instructions,
            promptPrefix: Self.analysisPromptPrefix
        )
        let prompt = """
        \(Self.analysisPromptPrefix)

        \(input)
        """

        do {
            let response = try await session.respond(to: prompt, generating: Analysis.self)
            let analysis = response.content
            return LocalAIResult(
                summary: analysis.summary,
                category: analysis.category.isEmpty ? "Uncategorized" : analysis.category,
                tags: analysis.tags,
                suggestions: analysis.suggestions,
                producedBy: .coreAI
            )
        } catch let error as LocalAIError {
            throw error
        } catch {
            throw LocalAIError.modelUnavailable(mode: .coreAI, reason: Self.reason(for: error))
        }
    }

    // MARK: UI tree generation

    static let uiInstructions = """
    You are a SwiftUI UI generator embedded in an Xcode assistant. Given a request, \
    output ONLY a JSON object describing a SwiftUI view tree — no prose, no Markdown.

    Node shape: { "type": String, "text"?: String, "systemImage"?: String, \
    "spacing"?: Number, "modifiers"?: [Modifier], "children"?: [Node] }.

    Allowed types: vstack, hstack, zstack, scroll, group, text, label, image, \
    button, spacer, divider, toggle, slider, progress, textfield, rectangle, \
    roundedrectangle, circle, capsule.

    Modifier shape: { "name": String, "value"?: Number, "value2"?: Number, \
    "text"?: String, "color"?: {red,green,blue,opacity}, "colors"?: [color] }.

    Allowed modifier names: padding, foreground, background, gradient, \
    cornerRadius, font, fontWeight, bold, frame, width, height, shadow, opacity.

    font.text ∈ {largeTitle,title,title2,title3,headline,subheadline,body,callout,caption,caption2}. \
    fontWeight.text ∈ {bold,semibold,medium,regular,light}. Colors use 0...1 channels. \
    Use SF Symbol names for systemImage. Keep the tree under ~40 nodes. Every node MUST have a "type".

    Example: {"type":"vstack","spacing":12,"modifiers":[{"name":"padding","value":16}],"children":[\
    {"type":"text","text":"Welcome","modifiers":[{"name":"font","text":"title"},{"name":"bold"}]},\
    {"type":"button","text":"Continue","modifiers":[{"name":"padding","value":12},\
    {"name":"gradient","colors":[{"red":0.2,"green":0.48,"blue":0.95,"opacity":1},{"red":0.55,"green":0.3,"blue":0.95,"opacity":1}]},\
    {"name":"foreground","color":{"red":1,"green":1,"blue":1,"opacity":1}},{"name":"cornerRadius","value":12}]}]}
    """
    static let uiPromptPrefix = "Build the SwiftUI UI for this request as JSON only:"

    func generateUITree(for request: String) async throws -> UINode {
        let model = SystemLanguageModel.default
        guard model.isAvailable else {
            throw LocalAIError.modelUnavailable(mode: .coreAI, reason: Self.availabilityDescription())
        }

        let session = Self.makeSession(
            instructions: Self.uiInstructions,
            promptPrefix: Self.uiPromptPrefix
        )
        let prompt = "\(Self.uiPromptPrefix)\n\n\(request)"

        // Low temperature → more deterministic, well-formed JSON (fewer misfires).
        let options = GenerationOptions(sampling: nil, temperature: 0.3, maximumResponseTokens: nil)

        do {
            let response = try await session.respond(to: prompt, options: options)
            let json = Self.extractJSON(from: response.content)
            guard let data = json.data(using: .utf8) else { throw LocalAIError.malformedResponse }
            return try JSONDecoder().decode(UINode.self, from: data)
        } catch let error as LocalAIError {
            throw error
        } catch is DecodingError {
            throw LocalAIError.malformedResponse
        } catch {
            throw LocalAIError.modelUnavailable(mode: .coreAI, reason: Self.reason(for: error))
        }
    }

    func chat(prompt: String, instructions: String) async throws -> String {
        let model = SystemLanguageModel.default
        guard model.isAvailable else {
            throw LocalAIError.modelUnavailable(mode: .coreAI, reason: Self.availabilityDescription())
        }
        let session = Self.makeSession(instructions: instructions, promptPrefix: "Documentation context:")
        do {
            let response = try await session.respond(to: prompt)
            return response.content
        } catch let error as LocalAIError {
            throw error
        } catch {
            throw LocalAIError.modelUnavailable(mode: .coreAI, reason: Self.reason(for: error))
        }
    }

    /// Pull the JSON object out of a model response that may include fences/prose.
    static func extractJSON(from raw: String) -> String {
        var text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if let fence = text.range(of: "```") {
            text = String(text[fence.upperBound...])
            if text.hasPrefix("json") { text = String(text.dropFirst(4)) }
            if let close = text.range(of: "```") { text = String(text[..<close.lowerBound]) }
        }
        if let open = text.firstIndex(of: "{"), let close = text.lastIndex(of: "}") {
            return String(text[open...close])
        }
        return text
    }

    static func prewarm() {
        guard SystemLanguageModel.default.isAvailable else { return }
        Task.detached(priority: .utility) {
            _ = Self.makeSession(
                instructions: Self.instructions,
                promptPrefix: Self.analysisPromptPrefix
            )
            _ = Self.makeSession(
                instructions: Self.uiInstructions,
                promptPrefix: Self.uiPromptPrefix
            )
            _ = Self.makeSession(
                instructions: "Answer Apple-platform developer questions concisely and technically.",
                promptPrefix: "Documentation context:"
            )
        }
    }

    private static func makeSession(instructions: String, promptPrefix: String? = nil) -> LanguageModelSession {
        let session = LanguageModelSession(instructions: instructions)
        if let promptPrefix {
            session.prewarm(promptPrefix: Prompt(promptPrefix))
        } else {
            session.prewarm()
        }
        return session
    }

    static var isReady: Bool { SystemLanguageModel.default.isAvailable }

    static func capability() -> ModelCapability {
        switch SystemLanguageModel.default.availability {
        case .available:
            return ModelCapability(
                mode: .coreAI,
                title: "Core AI",
                badge: "macOS 26",
                summary: "Apple Foundation Models through the system on-device model.",
                detail: "Ready - on-device Foundation Models are available.",
                status: .ready,
                systemImage: "sparkles",
                isNewSystem: true
            )
        case .unavailable(let reason):
            return ModelCapability(
                mode: .coreAI,
                title: "Core AI",
                badge: "macOS 26",
                summary: "Apple Foundation Models through the system on-device model.",
                detail: describe(reason),
                status: status(for: reason),
                systemImage: "sparkles",
                setupHint: setupHint(for: reason),
                isNewSystem: true
            )
        @unknown default:
            return ModelCapability(
                mode: .coreAI,
                title: "Core AI",
                badge: "macOS 26",
                summary: "Apple Foundation Models through the system on-device model.",
                detail: "The system model is unavailable.",
                status: .unavailable,
                systemImage: "sparkles",
                setupHint: "Check Apple Intelligence availability in System Settings.",
                isNewSystem: true
            )
        }
    }

    static func availabilityDescription() -> String {
        switch SystemLanguageModel.default.availability {
        case .available:
            return "Ready - on-device model available."
        case .unavailable(let reason):
            return describe(reason)
        @unknown default:
            return "The on-device model is unavailable."
        }
    }

    private static func reason(for error: Error) -> String {
        if let generationError = error as? LanguageModelSession.GenerationError {
            switch generationError {
            case .exceededContextWindowSize:
                return "The request is too large for the on-device model context. Shorten the input and try again."
            case .assetsUnavailable:
                return "Apple Intelligence model assets are not ready yet."
            case .guardrailViolation:
                return "The request was stopped by the system model's safety guardrails."
            case .unsupportedGuide:
                return "The requested structured output guide is not supported by the current system model."
            case .unsupportedLanguageOrLocale:
                return "The current language or locale is not supported by the system model."
            case .decodingFailure:
                return "The model response could not be decoded into the requested structure."
            case .rateLimited:
                return "The system model is temporarily rate limited. Try again shortly."
            case .concurrentRequests:
                return "The system model is already handling another request. Try again shortly."
            case .refusal:
                return "The system model refused this request."
            @unknown default:
                return generationError.localizedDescription
            }
        }
        return error.localizedDescription
    }

    private static func status(for reason: SystemLanguageModel.Availability.UnavailableReason) -> ModelCapability.Status {
        switch reason {
        case .deviceNotEligible:
            return .unavailable
        case .appleIntelligenceNotEnabled, .modelNotReady:
            return .attention
        @unknown default:
            return .unavailable
        }
    }

    private static func setupHint(for reason: SystemLanguageModel.Availability.UnavailableReason) -> String {
        switch reason {
        case .deviceNotEligible:
            return "Use a Mac that supports Apple Intelligence."
        case .appleIntelligenceNotEnabled:
            return "Turn on Apple Intelligence in System Settings."
        case .modelNotReady:
            return "Keep the Mac online and wait for the local model assets to finish downloading."
        @unknown default:
            return "Check Apple Intelligence availability in System Settings."
        }
    }

    private static func describe(_ reason: SystemLanguageModel.Availability.UnavailableReason) -> String {
        switch reason {
        case .deviceNotEligible:
            return "This device is not eligible for Apple Intelligence."
        case .appleIntelligenceNotEnabled:
            return "Turn on Apple Intelligence in System Settings to enable it."
        case .modelNotReady:
            return "The on-device model is downloading or not ready yet."
        @unknown default:
            return "The on-device model is unavailable."
        }
    }
}

#endif
