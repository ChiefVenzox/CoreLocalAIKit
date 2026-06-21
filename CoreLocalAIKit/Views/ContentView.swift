//
//  ContentView.swift
//  CoreLocalAIKit
//
//  Root layout: the real macOS sidebar + detail split (native window chrome,
//  traffic lights, and a native unified toolbar). The detail column routes to the
//  five purpose-built screens from the design — Docs Chat, Ask, Analyze Code,
//  Summarize, Tags — plus Settings.
//

import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var chat: ChatViewModel
    @EnvironmentObject private var assistant: AssistantViewModel
    @Environment(\.colorScheme) private var colorScheme

    @State private var selection: AppSection = .chat
    @State private var columnVisibility: NavigationSplitViewVisibility = .all

    private var activeCapability: ModelCapability { settings.modelMode.capability }

    var body: some View {
        NavigationSplitView(columnVisibility: $columnVisibility) {
            SidebarView(selection: $selection)
                .navigationSplitViewColumnWidth(min: 224, ideal: 236, max: 280)
        } detail: {
            detail
                .navigationTitle(selection.title)
                .navigationSubtitle(selection.subtitle)
        }
        .navigationSplitViewStyle(.balanced)
        .toolbar { toolbarContent }
    }

    @ViewBuilder
    private var detail: some View {
        switch selection {
        case .chat:        DocsChatScreen()
        case .ask:         AskScreen()
        case .analyzeCode: AnalyzeCodeScreen()
        case .summarize:   SummarizeScreen()
        case .tags:        TagsScreen()
        case .settings:    SettingsScreen()
        }
    }

    // MARK: Toolbar

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItemGroup(placement: .primaryAction) {
            // Active-model pill → Settings (the design's "Apple Intelligence ⌄").
            Button {
                selection = .settings
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "cpu").font(.system(size: 12, weight: .medium))
                    Text(activeCapability.title).font(.system(size: 12, weight: .medium))
                    Image(systemName: "chevron.down").font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(.tertiary)
                }
            }
            .help("Active on-device model — open Settings to change")

            // Theme toggle (sun / moon).
            Button {
                settings.toggleTheme(resolving: colorScheme)
            } label: {
                Image(systemName: colorScheme == .dark ? "sun.max" : "moon")
            }
            .help("Toggle light / dark appearance")

            // New (context-aware): fresh chat or cleared input.
            Button {
                startNew()
            } label: {
                Image(systemName: "plus")
            }
            .help("New")
        }
    }

    private func startNew() {
        switch selection {
        case .chat:
            chat.clear()
        case .ask, .analyzeCode, .summarize, .tags:
            assistant.inputText = ""
            selection = selection == .tags ? .analyzeCode : selection
        case .settings:
            break
        }
    }
}
