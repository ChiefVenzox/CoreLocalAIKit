//
//  AppSection.swift
//  CoreLocalAIKit
//
//  The sidebar destinations. Ask / Analyze Code / Summarize / Tags all drive the
//  same assistant panel but with a different "focus" so the relevant part of the
//  result is emphasized. Settings is a separate destination.
//

import Foundation

public enum AppSection: String, CaseIterable, Identifiable, Sendable {
    case chat
    case ask
    case analyzeCode
    case summarize
    case tags
    case settings

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .chat:        return "Docs Chat"
        case .ask:         return "Ask"
        case .analyzeCode: return "Analyze Code"
        case .summarize:   return "Summarize"
        case .tags:        return "Tags"
        case .settings:    return "Settings"
        }
    }

    public var systemImage: String {
        switch self {
        case .chat:        return "sparkles"
        case .ask:         return "bubble.left.and.text.bubble.right"
        case .analyzeCode: return "chevron.left.forwardslash.chevron.right"
        case .summarize:   return "text.alignleft"
        case .tags:        return "tag"
        case .settings:    return "gearshape"
        }
    }

    /// The toolbar subtitle shown beside the title (from the design's `NAV.sub`).
    public var subtitle: String {
        switch self {
        case .chat:        return "Apple documentation · semantic search"
        case .ask:         return "Quick on-device answers"
        case .analyzeCode: return "Summary, tags & suggestions"
        case .summarize:   return "Condense any text on-device"
        case .tags:        return "Auto-organized library"
        case .settings:    return "Models, privacy & appearance"
        }
    }

    /// The four analysis sections that share the assistant panel.
    public static let analysisSections: [AppSection] = [.ask, .analyzeCode, .summarize, .tags]
}
