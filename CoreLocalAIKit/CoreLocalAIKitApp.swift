//
//  CoreLocalAIKitApp.swift
//  CoreLocalAIKit
//
//  App entry point. This opens a real macOS window (a WindowGroup) on launch —
//  it is not a Preview-only target. The shared `AppSettings` and
//  `AssistantViewModel` are injected once here and flow down through the views.
//

import SwiftUI

@main
struct CoreLocalAIKitApp: App {

    // Created once and shared across every scene so the panel and the macOS
    // Settings window observe the same state.
    @StateObject private var settings: AppSettings
    @StateObject private var history: HistoryStore
    @StateObject private var assistant: AssistantViewModel
    @StateObject private var chat: ChatViewModel
    @StateObject private var ask: AskViewModel
    @StateObject private var summarize: SummarizeViewModel

    init() {
        let settings = AppSettings()
        let history = HistoryStore()
        let engine = LocalAIEngine(mode: settings.modelMode)
        _settings = StateObject(wrappedValue: settings)
        _history = StateObject(wrappedValue: history)
        _assistant = StateObject(wrappedValue: AssistantViewModel(engine: engine,
                                                                  settings: settings,
                                                                  history: history))
        _chat = StateObject(wrappedValue: ChatViewModel(settings: settings))
        _ask = StateObject(wrappedValue: AskViewModel(settings: settings))
        _summarize = StateObject(wrappedValue: SummarizeViewModel())
        CoreAIProvider.prewarm()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(settings)
                .environmentObject(history)
                .environmentObject(assistant)
                .environmentObject(chat)
                .environmentObject(ask)
                .environmentObject(summarize)
                .tint(settings.accent.color)
                .preferredColorScheme(settings.appearance.colorScheme)
                .frame(minWidth: 860, minHeight: 560)
        }
        .defaultSize(width: 940, height: 620)
        .windowResizability(.contentMinSize)
        .commands {
            CommandGroup(replacing: .newItem) {} // single-window assistant
        }

        // Native macOS Settings (⌘,) window, sharing the same state objects.
        Settings {
            SettingsView()
                .environmentObject(settings)
                .environmentObject(history)
                .environmentObject(assistant)
                .tint(settings.accent.color)
                .preferredColorScheme(settings.appearance.colorScheme)
        }
    }
}
