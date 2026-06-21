//
//  ModelMode.swift
//  CoreLocalAIKit
//
//  Which on-device backend the engine should route to. Everything stays local;
//  there is deliberately no `.cloud` case.
//

import Foundation

public enum ModelMode: String, CaseIterable, Identifiable, Codable, Sendable {
    case mock
    case coreML
    case coreAI

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .mock:   return "Mock"
        case .coreML: return "Core ML"
        case .coreAI: return "Core AI"
        }
    }

    public var subtitle: String {
        switch self {
        case .mock:   return "On-device NaturalLanguage analysis (default)"
        case .coreML: return "On-device Core ML text classifier"
        case .coreAI: return "On-device Apple Intelligence (Foundation Models)"
        }
    }

    /// Whether this mode has a real implementation path in this build.
    /// `coreAI` is implemented but runtime-gated by Apple Intelligence
    /// availability; `coreML` runs a bundled Core ML classifier.
    public var isImplemented: Bool {
        switch self {
        case .mock, .coreAI, .coreML: return true
        }
    }
}
