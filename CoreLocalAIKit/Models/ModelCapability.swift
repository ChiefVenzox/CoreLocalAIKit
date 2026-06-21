//
//  ModelCapability.swift
//  CoreLocalAIKit
//
//  A small product-facing description of each local backend. Views use this
//  instead of branching directly on provider implementation details.
//

import Foundation

public struct ModelCapability: Equatable, Sendable {
    public enum Status: String, Equatable, Sendable {
        case ready
        case attention
        case unavailable

        public var isReady: Bool { self == .ready }

        public var label: String {
            switch self {
            case .ready: return "Ready"
            case .attention: return "Setup needed"
            case .unavailable: return "Unavailable"
            }
        }

        public var systemImage: String {
            switch self {
            case .ready: return "checkmark.seal.fill"
            case .attention: return "exclamationmark.triangle.fill"
            case .unavailable: return "xmark.octagon.fill"
            }
        }
    }

    public var mode: ModelMode
    public var title: String
    public var badge: String
    public var summary: String
    public var detail: String
    public var status: Status
    public var systemImage: String
    public var setupHint: String?
    public var isNewSystem: Bool

    public var isReady: Bool { status.isReady }

    public init(
        mode: ModelMode,
        title: String,
        badge: String,
        summary: String,
        detail: String,
        status: Status,
        systemImage: String,
        setupHint: String? = nil,
        isNewSystem: Bool = false
    ) {
        self.mode = mode
        self.title = title
        self.badge = badge
        self.summary = summary
        self.detail = detail
        self.status = status
        self.systemImage = systemImage
        self.setupHint = setupHint
        self.isNewSystem = isNewSystem
    }
}

public extension ModelCapability {
    static let mock = ModelCapability(
        mode: .mock,
        title: "Mock",
        badge: "Fallback",
        summary: "Deterministic local NLP fallback.",
        detail: "Uses NaturalLanguage plus Swift-aware heuristics. Always available and fully offline.",
        status: .ready,
        systemImage: "shield.lefthalf.filled"
    )
}

public extension ModelMode {
    var capability: ModelCapability {
        switch self {
        case .mock:
            return .mock
        case .coreML:
            return CoreMLProvider.capability
        case .coreAI:
            return CoreAIProvider.capability
        }
    }
}
