//
//  GeneratedComponent.swift
//  CoreLocalAIKit
//
//  A pure-data description of a UI component the engine generated from a natural
//  language request (e.g. "a liquid gradient button", "a checklist", "a tab
//  bar"). The spec drives BOTH the live SwiftUI preview and the generated source
//  code, so what you see equals what you copy. Codable so it persists.
//

import Foundation

/// The kind of component the engine can generate.
public enum ComponentKind: String, Codable, Hashable, CaseIterable, Sendable {
    case button
    case toggle
    case checklist
    case tabBar
    case navigationList
    case card
    case textField
    case segmented
    case slider
    case progress

    public var title: String {
        switch self {
        case .button:         return "Button"
        case .toggle:         return "Toggle"
        case .checklist:      return "Checklist"
        case .tabBar:         return "Tab Bar"
        case .navigationList: return "Navigation List"
        case .card:           return "Card"
        case .textField:      return "Text Field"
        case .segmented:      return "Segmented Control"
        case .slider:         return "Slider"
        case .progress:       return "Progress Bar"
        }
    }

    public var systemImage: String {
        switch self {
        case .button:         return "capsule"
        case .toggle:         return "switch.2"
        case .checklist:      return "checklist"
        case .tabBar:         return "squares.below.rectangle"
        case .navigationList: return "list.bullet.rectangle"
        case .card:           return "rectangle.portrait"
        case .textField:      return "character.cursor.ibeam"
        case .segmented:      return "rectangle.split.3x1"
        case .slider:         return "slider.horizontal.3"
        case .progress:       return "hourglass"
        }
    }
}

/// Visual styles supported for buttons.
public enum ButtonVisualStyle: String, Codable, Hashable, CaseIterable, Sendable {
    case liquidGradient
    case glass
    case neon
    case filled
    case outline
    case pill

    public var title: String {
        switch self {
        case .liquidGradient: return "Liquid Gradient"
        case .glass:          return "Glass"
        case .neon:           return "Neon Glow"
        case .filled:         return "Filled Gradient"
        case .outline:        return "Outline"
        case .pill:           return "Pill"
        }
    }

    public var typeName: String {
        switch self {
        case .liquidGradient: return "LiquidGradientButton"
        case .glass:          return "GlassButton"
        case .neon:           return "NeonButton"
        case .filled:         return "GradientButton"
        case .outline:        return "OutlineButton"
        case .pill:           return "PillButton"
        }
    }
}

/// An RGBA color as plain numbers so it stays Codable and UI-framework free.
/// Decoding is lenient (missing/extra fields tolerated) so model-generated JSON
/// decodes reliably.
public struct RGBAColor: Codable, Hashable, Sendable {
    public var red: Double
    public var green: Double
    public var blue: Double
    public var opacity: Double

    public init(_ red: Double, _ green: Double, _ blue: Double, _ opacity: Double = 1) {
        self.red = red
        self.green = green
        self.blue = blue
        self.opacity = opacity
    }

    private enum CodingKeys: String, CodingKey { case red, green, blue, opacity }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        func clamp(_ v: Double?) -> Double { min(1, max(0, v ?? 0)) }
        self.red = clamp(try c.decodeIfPresent(Double.self, forKey: .red))
        self.green = clamp(try c.decodeIfPresent(Double.self, forKey: .green))
        self.blue = clamp(try c.decodeIfPresent(Double.self, forKey: .blue))
        self.opacity = min(1, max(0, try c.decodeIfPresent(Double.self, forKey: .opacity) ?? 1))
    }
}

/// A row / tab / option inside a multi-element component.
public struct ComponentItem: Codable, Hashable, Sendable {
    public var title: String
    public var systemImage: String?
    public var isOn: Bool

    public init(_ title: String, systemImage: String? = nil, isOn: Bool = false) {
        self.title = title
        self.systemImage = systemImage
        self.isOn = isOn
    }
}

/// Everything needed to render and to print a component. A single flexible spec
/// keeps the type Codable and easy to persist; each field is interpreted per
/// `kind`.
public struct ComponentSpec: Codable, Hashable, Sendable {
    public var kind: ComponentKind
    public var buttonStyle: ButtonVisualStyle   // only used when kind == .button
    public var label: String                    // primary title / placeholder
    public var items: [ComponentItem]           // rows / tabs / options
    public var colors: [RGBAColor]
    public var cornerRadius: Double
    /// Explicit foreground (text) color. When nil, a contrasting default is used.
    public var foreground: RGBAColor?
    /// Scale-up-on-hover interaction.
    public var hover: Bool
    /// Soft accent glow shadow.
    public var glow: Bool

    public init(kind: ComponentKind,
                buttonStyle: ButtonVisualStyle = .filled,
                label: String = "",
                items: [ComponentItem] = [],
                colors: [RGBAColor] = [],
                cornerRadius: Double = 14,
                foreground: RGBAColor? = nil,
                hover: Bool = false,
                glow: Bool = false) {
        self.kind = kind
        self.buttonStyle = buttonStyle
        self.label = label
        self.items = items
        self.colors = colors
        self.cornerRadius = cornerRadius
        self.foreground = foreground
        self.hover = hover
        self.glow = glow
    }

    /// First color, or a sensible default accent.
    public var accent: RGBAColor {
        colors.first ?? RGBAColor(0.20, 0.48, 0.95)
    }

    /// Text color for filled/gradient/pill buttons: the explicit foreground, or
    /// black/white chosen to contrast against the fill.
    public var textColor: RGBAColor {
        if let foreground { return foreground }
        let luminance = 0.299 * accent.red + 0.587 * accent.green + 0.114 * accent.blue
        return luminance > 0.65 ? RGBAColor(0.10, 0.10, 0.12) : RGBAColor(1, 1, 1)
    }

    /// Human title, e.g. "Liquid Gradient Button" or "Checklist".
    public var displayTitle: String {
        switch kind {
        case .button: return "\(buttonStyle.title) Button"
        default:      return kind.title
        }
    }

    /// Generated reusable view type name.
    public var typeName: String {
        switch kind {
        case .button:         return buttonStyle.typeName
        case .toggle:         return "StyledToggle"
        case .checklist:      return "ChecklistView"
        case .tabBar:         return "CustomTabBar"
        case .navigationList: return "NavigationListView"
        case .card:           return "InfoCard"
        case .textField:      return "StyledTextField"
        case .segmented:      return "SegmentedControlView"
        case .slider:         return "StyledSlider"
        case .progress:       return "ProgressBarView"
        }
    }
}

/// A generated component: a title, its spec (for the live preview), and the
/// standalone SwiftUI source code (for copy / paste).
public struct GeneratedComponent: Codable, Hashable, Sendable {
    public var title: String
    public var spec: ComponentSpec
    public var code: String

    public init(title: String, spec: ComponentSpec, code: String) {
        self.title = title
        self.spec = spec
        self.code = code
    }
}
