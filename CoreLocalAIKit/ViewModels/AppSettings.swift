//
//  AppSettings.swift
//  CoreLocalAIKit
//
//  Observable, UserDefaults-backed settings shared across the app. Kept separate
//  from any view so the panel and the macOS Settings window stay in sync.
//

import Foundation
import Combine
import SwiftUI

@MainActor
public final class AppSettings: ObservableObject {

    private enum Key {
        static let modelMode = "settings.modelMode"
        static let saveHistory = "settings.saveHistory"
        static let showSuggestions = "settings.showSuggestions"
        static let appearance = "settings.appearance"
        static let accent = "settings.accent"
        static let reindexOnLaunch = "settings.reindexOnLaunch"
    }

    private let defaults: UserDefaults

    /// Which on-device backend the engine should use.
    @Published public var modelMode: ModelMode {
        didSet {
            defaults.set(modelMode.rawValue, forKey: Key.modelMode)
            if modelMode == .coreAI {
                CoreAIProvider.prewarm()
            }
        }
    }

    /// Privacy mode is fixed to local-only in this build; exposed for the UI.
    public let isLocalOnly = true

    /// Persist analyzed results to the in-app history list.
    @Published public var saveHistory: Bool {
        didSet { defaults.set(saveHistory, forKey: Key.saveHistory) }
    }

    /// Show the "Possible improvements" section in results.
    @Published public var showDeveloperSuggestions: Bool {
        didSet { defaults.set(showDeveloperSuggestions, forKey: Key.showSuggestions) }
    }

    /// Window appearance (light / dark / follow system). Drives the design's
    /// toolbar theme toggle and the Settings appearance segment.
    @Published public var appearance: Appearance {
        didSet { defaults.set(appearance.rawValue, forKey: Key.appearance) }
    }

    /// The selected accent swatch, applied app-wide via `.tint`.
    @Published public var accent: AccentChoice {
        didSet { defaults.set(accent.rawValue, forKey: Key.accent) }
    }

    /// Re-index the on-device documentation embeddings on each launch.
    @Published public var reindexOnLaunch: Bool {
        didSet { defaults.set(reindexOnLaunch, forKey: Key.reindexOnLaunch) }
    }

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.modelMode = ModelMode(rawValue: defaults.string(forKey: Key.modelMode) ?? "") ?? .mock
        self.saveHistory = defaults.object(forKey: Key.saveHistory) as? Bool ?? true
        self.showDeveloperSuggestions = defaults.object(forKey: Key.showSuggestions) as? Bool ?? true
        self.appearance = Appearance(rawValue: defaults.string(forKey: Key.appearance) ?? "") ?? .system
        self.accent = AccentChoice(rawValue: defaults.string(forKey: Key.accent) ?? "") ?? .indigo
        self.reindexOnLaunch = defaults.object(forKey: Key.reindexOnLaunch) as? Bool ?? true
    }

    /// Flip between explicit light/dark (used by the toolbar theme toggle). From
    /// `system` it resolves against the supplied environment scheme first.
    public func toggleTheme(resolving current: ColorScheme) {
        switch appearance {
        case .light: appearance = .dark
        case .dark:  appearance = .light
        case .system: appearance = (current == .dark) ? .light : .dark
        }
    }
}
