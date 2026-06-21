//
//  Appearance.swift
//  CoreLocalAIKit
//
//  User-facing appearance choices surfaced by the design handoff: a light/dark/
//  system theme and a curated accent palette. These are real, persisted settings
//  (see AppSettings) — the toolbar theme toggle and the Settings screen both
//  drive them, and the whole window reacts via `.preferredColorScheme` + `.tint`.
//

import SwiftUI

/// The window's appearance. `system` follows the macOS setting (the native
/// default); the design's toolbar toggle flips between explicit light/dark.
public enum Appearance: String, CaseIterable, Identifiable, Codable, Sendable {
    case system
    case light
    case dark

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .system: return "System"
        case .light:  return "Light"
        case .dark:   return "Dark"
        }
    }

    public var systemImage: String {
        switch self {
        case .system: return "circle.lefthalf.filled"
        case .light:  return "sun.max"
        case .dark:   return "moon"
        }
    }

    /// The concrete scheme to hand SwiftUI, or `nil` to follow the system.
    public var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light:  return .light
        case .dark:   return .dark
        }
    }
}

/// The accent swatches offered by the design (`#5E5CE6 · #0A84FF · #30D158 ·
/// #FF9F0A · #BF5AF2`). Indigo is the brand default and matches the asset
/// catalog AccentColor.
public enum AccentChoice: String, CaseIterable, Identifiable, Codable, Sendable {
    case indigo
    case blue
    case green
    case orange
    case purple

    public var id: String { rawValue }

    /// The exact hex from the handoff's `--accent` palette.
    public var hex: String {
        switch self {
        case .indigo: return "#5E5CE6"
        case .blue:   return "#0A84FF"
        case .green:  return "#30D158"
        case .orange: return "#FF9F0A"
        case .purple: return "#BF5AF2"
        }
    }

    public var color: Color { Color(hex: hex) }

    public var label: String {
        switch self {
        case .indigo: return "Indigo"
        case .blue:   return "Blue"
        case .green:  return "Green"
        case .orange: return "Orange"
        case .purple: return "Purple"
        }
    }
}
