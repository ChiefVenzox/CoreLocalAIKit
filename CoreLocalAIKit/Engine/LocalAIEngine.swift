//
//  LocalAIEngine.swift
//  CoreLocalAIKit
//
//  The facade the app talks to. It owns one instance of each provider and routes
//  `analyze(_:)` to whichever mode is currently selected. The engine itself
//  conforms to `LocalAIModel`, so callers never branch on the backend.
//

import Foundation

public final class LocalAIEngine: LocalAIModel, @unchecked Sendable {

    /// The currently active backend. Driven by Settings.
    public var mode: ModelMode

    private let providers: [ModelMode: LocalAIModel]
    private let componentGenerator = ComponentGenerator()
    private let screenComposer = ScreenComposer()

    public init(
        mode: ModelMode = .mock,
        mock: LocalAIModel = MockProvider(),
        coreML: LocalAIModel = CoreMLProvider(),
        coreAI: LocalAIModel = CoreAIProvider()
    ) {
        self.mode = mode
        self.providers = [
            .mock: mock,
            .coreML: coreML,
            .coreAI: coreAI
        ]
    }

    /// Route to the active provider. Runtime-gated providers fall back through
    /// Core ML and then the deterministic local analyzer, so the panel keeps
    /// producing useful output even when Apple Intelligence is not ready.
    ///
    /// After the provider returns, the input is checked for a UI component
    /// request (e.g. "a liquid gradient button"). When one is found, the result
    /// is enriched with the generated component so the panel can show a live
    /// preview and copy-paste code — regardless of which backend ran.
    public func analyze(_ input: String) async throws -> LocalAIResult {
        var attempted: [ModelMode] = []
        var fallbackNotices: [String] = []
        var activeMode = mode
        var lastError: Error?

        while !attempted.contains(activeMode) {
            attempted.append(activeMode)
            let provider = providers[activeMode] ?? providers[.mock]!

            do {
                var result = try await provider.analyze(input)
                if !fallbackNotices.isEmpty {
                    result.tags = Self.merge(["Fallback", result.producedBy.title], into: result.tags)
                    result.suggestions = fallbackNotices + result.suggestions.filter { notice in
                        !fallbackNotices.contains(notice)
                    }
                }

                if Self.looksLikeUIRequest(input) {
                    await enrichWithUI(input, into: &result)
                }
                return result
            } catch {
                lastError = error
                guard Self.canFallback(from: error),
                      let fallback = nextFallback(after: activeMode, attempted: attempted) else {
                    throw error
                }
                fallbackNotices.append(Self.fallbackNotice(
                    failedMode: activeMode,
                    error: error,
                    fallbackMode: fallback
                ))
                activeMode = fallback
            }
        }

        throw lastError ?? LocalAIError.providerUnavailable(mode)
    }

    /// Decide how to build a UI for the request:
    ///   • Core AI selected + ready  → the on-device LLM drives it (honors any
    ///     instruction: colors, effects, pasted specs). This is the flexible path.
    ///   • Otherwise                 → deterministic, offline composer / catalog.
    ///   • LLM as a final fallback when available.
    private func enrichWithUI(_ input: String, into result: inout LocalAIResult) async {
        // 1. Deterministic multi-element / screen composer — reliable.
        if let composed = screenComposer.compose(for: input) {
            applyComposed(composed, into: &result)
            return
        }
        // 2. Deterministic single component — predictable, honors colors/effects.
        if let component = componentGenerator.component(for: input) {
            applyCurated(component, into: &result)
            return
        }
        // 3. Only what the catalog can't recognize goes to the on-device LLM.
        //    (The small model is unreliable for simple components, so it is the
        //    fallback — not the first choice.)
        if CoreAIProvider.isReady, await attachFreeForm(input, into: &result) {
            return
        }
        result.suggestions = ["Couldn't match that to a component. Try naming one "
            + "(\"a white button\", \"a checklist\", \"a login screen\")."] + result.suggestions
    }

    /// Ask the on-device LLM for a renderable UI tree. Returns whether it worked.
    @discardableResult
    private func attachFreeForm(_ input: String, into result: inout LocalAIResult) async -> Bool {
        do {
            let node = try await CoreAIProvider.generateUITree(for: input)
            result.freeFormComponent = FreeFormComponent(
                title: "Generated UI",
                code: UINodeCodeWriter.code(for: node),
                node: node
            )
            result.component = nil
            result.category = "UI Component"
            result.summary = "Generated a custom SwiftUI layout from your request — "
                + "see the live preview and code below."
            result.tags = Self.merge(["SwiftUI", "Generated UI"], into: result.tags)
            result.suggestions = ["Add detail (colors, effects, layout) or paste a spec to refine the result."]
            return true
        } catch {
            return false
        }
    }

    private func applyComposed(_ composed: FreeFormComponent, into result: inout LocalAIResult) {
        result.freeFormComponent = composed
        result.component = nil
        result.category = "UI Screen"
        result.summary = "Composed a \(composed.title.lowercased()) on-device — "
            + "see the live preview and SwiftUI code below."
        result.tags = Self.merge(["SwiftUI", composed.title], into: result.tags)
        result.suggestions = [
            "Name elements to customize, e.g. \"login with email, password, remember me, sign in\".",
            "Turn on Apple Intelligence + Core AI for fully free-form layouts."
        ]
    }

    private func applyCurated(_ component: GeneratedComponent, into result: inout LocalAIResult) {
        result.component = component
        result.category = "UI Component"
        result.summary = "Generated a \(component.title.lowercased()) — "
            + "see the live preview and copy-paste SwiftUI code below."
        result.tags = Self.merge(["SwiftUI", component.spec.kind.title], into: result.tags)
        result.suggestions = [
            "Tweak the colors, labels, or items — e.g. \"a solid white button\", \"a green pill button\".",
            "For arbitrary effects/layouts, turn on Apple Intelligence and pick Core AI."
        ]
    }

    /// Heuristic: does this read like a request to build UI?
    private static func looksLikeUIRequest(_ input: String) -> Bool {
        let lower = input.lowercased()
        return Self.uiKeywords.contains { lower.contains($0) }
    }

    private static let uiKeywords: [String] = [
        "view", "screen", "component", "layout", "ui", "interface", "card", "button",
        "list", "form", "bar", "picker", "toggle", "slider", "header", "footer", "grid",
        "profile", "login", "sign up", "signup", "sign in", "settings", "dashboard",
        "banner", "badge", "avatar", "alert", "sheet", "menu", "navigation", "stepper",
        "ekran", "görünüm", "arayüz", "arayuz", "kart", "liste", "form", "buton", "düğme",
        "giriş", "profil", "ayarlar", "başlık", "menü", "tablo", "ızgara", "sayfa"
    ]

    private static func merge(_ leading: [String], into existing: [String], limit: Int = 8) -> [String] {
        var result = leading
        for tag in existing where !result.contains(where: { $0.caseInsensitiveCompare(tag) == .orderedSame }) {
            result.append(tag)
        }
        return Array(result.prefix(limit))
    }

    private func nextFallback(after mode: ModelMode, attempted: [ModelMode]) -> ModelMode? {
        for candidate in Self.fallbackOrder(after: mode)
            where !attempted.contains(candidate) && providers[candidate] != nil {
            return candidate
        }
        return nil
    }

    private static func fallbackOrder(after mode: ModelMode) -> [ModelMode] {
        switch mode {
        case .coreAI:
            return [.coreML, .mock]
        case .coreML:
            return [.mock]
        case .mock:
            return []
        }
    }

    private static func canFallback(from error: Error) -> Bool {
        guard let error = error as? LocalAIError else { return false }
        switch error {
        case .providerUnavailable, .modelUnavailable, .malformedResponse:
            return true
        case .emptyInput:
            return false
        }
    }

    private static func fallbackNotice(
        failedMode: ModelMode,
        error: Error,
        fallbackMode: ModelMode
    ) -> String {
        "\(failedMode.title) could not run (\(fallbackReason(from: error))). "
            + "Used \(fallbackMode.title) locally so the request still completed."
    }

    private static func fallbackReason(from error: Error) -> String {
        guard let error = error as? LocalAIError else { return error.localizedDescription }
        switch error {
        case .emptyInput:
            return "empty input"
        case .providerUnavailable(let mode):
            return "\(mode.title) is not compiled into this build"
        case .modelUnavailable(_, let reason):
            return reason
        case .malformedResponse:
            return "the response could not be parsed"
        }
    }
}
