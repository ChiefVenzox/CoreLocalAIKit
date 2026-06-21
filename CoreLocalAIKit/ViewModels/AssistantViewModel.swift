//
//  AssistantViewModel.swift
//  CoreLocalAIKit
//
//  Drives the assistant panel: holds the input, talks to the engine off the main
//  thread via async/await, and publishes results / errors / loading state back
//  to the UI. This is the single place the views read and write.
//

import Foundation
import Combine

@MainActor
public final class AssistantViewModel: ObservableObject {

    // MARK: Inputs
    @Published public var inputText: String = ""

    // MARK: Outputs
    @Published public private(set) var result: LocalAIResult?
    @Published public private(set) var isRunning: Bool = false
    @Published public private(set) var errorMessage: String?

    private let engine: LocalAIEngine
    private let settings: AppSettings
    private let history: HistoryStore
    private var runTask: Task<Void, Never>?

    public init(engine: LocalAIEngine = LocalAIEngine(),
                settings: AppSettings,
                history: HistoryStore) {
        self.engine = engine
        self.settings = settings
        self.history = history
    }

    public var canRun: Bool {
        !isRunning && !inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// Run a local analysis using the currently selected backend.
    public func runAnalysis() {
        runTask?.cancel()
        errorMessage = nil

        // Keep the engine's backend in sync with the user's settings choice.
        engine.mode = settings.modelMode

        let input = inputText
        isRunning = true

        runTask = Task { [weak self] in
            guard let self else { return }
            do {
                let result = try await self.engine.analyze(input)
                if Task.isCancelled { return }
                self.apply(result)
            } catch is CancellationError {
                // Superseded by a newer run — ignore.
            } catch {
                if Task.isCancelled { return }
                self.errorMessage = (error as? LocalAIError)?.errorDescription
                    ?? error.localizedDescription
            }
            self.isRunning = false
        }
    }

    /// Restore a previous result from history into the panel.
    public func restore(_ item: LocalAIResult) {
        result = item
        errorMessage = nil
    }

    public func loadSample() {
        inputText = Self.sampleSwift
    }

    // MARK: Export

    /// Copy the current result to the pasteboard as Markdown.
    public func copyResultAsMarkdown() {
        guard let result else { return }
        ClipboardExport.copy(result.markdownExport())
    }

    /// Export the current result to a file via the macOS save panel.
    public func exportResult() {
        guard let result else { return }
        ClipboardExport.exportMarkdown(result.markdownExport())
    }

    // MARK: Private

    private func apply(_ newResult: LocalAIResult) {
        result = newResult
        if settings.saveHistory {
            history.add(newResult)
        }
    }

    private static let sampleSwift = """
    import SwiftUI

    struct CounterView: View {
        @State private var count = 0

        var body: some View {
            VStack {
                Text("Count: \\(count)")
                Button("Increment") { count += 1 }
            }
            .padding()
        }
    }
    """
}
