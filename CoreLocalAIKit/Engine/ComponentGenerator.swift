//
//  ComponentGenerator.swift
//  CoreLocalAIKit
//
//  Turns a natural-language UI request into a `GeneratedComponent`: a spec used
//  for the live preview plus standalone SwiftUI source code that reproduces it.
//  Fully deterministic and on-device — understands many component kinds and both
//  English and Turkish keywords. Returns nil when the input isn't a recognizable
//  component request.
//

import Foundation

public struct ComponentGenerator: Sendable {

    public init() {}

    public func component(for input: String) -> GeneratedComponent? {
        let lower = input.lowercased()
        guard let kind = detectKind(lower) else { return nil }

        let colors = detectColors(lower, kind: kind)
        let spec = buildSpec(kind: kind, input: input, lower: lower, colors: colors)
        let code = SwiftCodeWriter.code(for: spec)
        return GeneratedComponent(title: spec.displayTitle, spec: spec, code: code)
    }

    // MARK: Kind detection

    /// Ordered so more specific kinds win (checklist before generic list, etc.).
    private static let kindKeywords: [(ComponentKind, [String])] = [
        (.checklist,      ["checklist", "check list", "to-do", "todo", "task list", "görev", "yapılacak", "kontrol listesi"]),
        (.tabBar,         ["tab bar", "tabbar", "tab view", "tabview", "sekme", "alt menü", "alt menu"]),
        (.navigationList, ["navigation", "nav stack", "navstack", "settings list", "menu list", "menü", "menu", "list", "liste", "ayarlar"]),
        (.segmented,      ["segmented", "segment", "segmented control"]),
        (.toggle,         ["toggle", "switch", "anahtar", "açma kapama", "acma kapama"]),
        (.textField,      ["text field", "textfield", "input field", "search field", "text input", "metin alanı", "giriş alanı", "arama"]),
        (.slider,         ["slider", "kaydırıcı", "kaydirici", "sürgü", "surgu"]),
        (.progress,       ["progress", "loading bar", "ilerleme", "yükleme çubuğu", "yukleme cubugu"]),
        (.card,           ["card", "kart"]),
        (.button,         ["button", "buton", "düğme", "dugme"])
    ]

    private func detectKind(_ lower: String) -> ComponentKind? {
        for (kind, keywords) in Self.kindKeywords where keywords.contains(where: { lower.contains($0) }) {
            return kind
        }
        return nil
    }

    // MARK: Spec building

    private func buildSpec(kind: ComponentKind, input: String, lower: String, colors: [RGBAColor]) -> ComponentSpec {
        let parsedItems = parseItemTitles(from: input)

        switch kind {
        case .button:
            let style = detectButtonStyle(lower)
            return ComponentSpec(
                kind: .button,
                buttonStyle: style,
                label: detectLabel(in: input) ?? "Get Started",
                colors: detectButtonColors(lower, style: style),
                cornerRadius: detectRadius(lower, style: style),
                hover: lower.contains("hover"),
                glow: lower.contains("glow") || lower.contains("shadow") || lower.contains("parla")
            )

        case .toggle:
            return ComponentSpec(kind: .toggle,
                                 label: detectLabel(in: input) ?? "Enable notifications",
                                 colors: colors)

        case .checklist:
            let titles = parsedItems.isEmpty
                ? ["Design the UI", "Build the engine", "Write tests", "Ship it"]
                : parsedItems
            let items = titles.enumerated().map { ComponentItem($0.element, isOn: $0.offset == 0) }
            return ComponentSpec(kind: .checklist, label: detectLabel(in: input) ?? "Tasks",
                                 items: items, colors: colors)

        case .tabBar:
            let titles = parsedItems.isEmpty ? ["Home", "Search", "Profile"] : parsedItems
            let items = titles.map { ComponentItem($0, systemImage: Self.icon(for: $0)) }
            return ComponentSpec(kind: .tabBar, items: items, colors: colors)

        case .navigationList:
            let titles = parsedItems.isEmpty ? ["Account", "Notifications", "Privacy", "About"] : parsedItems
            let items = titles.map { ComponentItem($0, systemImage: Self.icon(for: $0)) }
            return ComponentSpec(kind: .navigationList, label: detectLabel(in: input) ?? "Settings",
                                 items: items, colors: colors)

        case .card:
            return ComponentSpec(kind: .card,
                                 label: detectLabel(in: input) ?? "Card Title",
                                 items: [ComponentItem("A short supporting description goes here.")],
                                 colors: colors, cornerRadius: 16)

        case .textField:
            return ComponentSpec(kind: .textField,
                                 label: detectLabel(in: input) ?? "Search…",
                                 colors: colors, cornerRadius: 10)

        case .segmented:
            let titles = parsedItems.isEmpty ? ["Day", "Week", "Month"] : parsedItems
            return ComponentSpec(kind: .segmented, items: titles.map { ComponentItem($0) }, colors: colors)

        case .slider:
            return ComponentSpec(kind: .slider, label: detectLabel(in: input) ?? "Brightness", colors: colors)

        case .progress:
            return ComponentSpec(kind: .progress, label: detectLabel(in: input) ?? "Uploading…", colors: colors)
        }
    }

    // MARK: Buttons

    private func detectButtonStyle(_ lower: String) -> ButtonVisualStyle {
        if lower.contains("liquid") || lower.contains("sıvı") { return .liquidGradient }
        if lower.contains("glass") || lower.contains("cam") || lower.contains("blur") { return .glass }
        if lower.contains("neon") || lower.contains("glow") || lower.contains("parla") { return .neon }
        if lower.contains("pill") || lower.contains("hap") || lower.contains("capsule") { return .pill }
        if lower.contains("outline") || lower.contains("bordered") || lower.contains("çerçeve") || lower.contains("border") { return .outline }
        if wantsSolid(lower) { return .filled }
        if lower.contains("gradient") || lower.contains("degrade") || lower.contains("geçiş") { return .liquidGradient }
        return .filled
    }

    private func wantsSolid(_ lower: String) -> Bool {
        lower.contains("solid") || lower.contains("flat") || lower.contains("plain")
            || lower.contains("düz") || lower.contains("tek renk")
    }

    private func detectButtonColors(_ lower: String, style: ButtonVisualStyle) -> [RGBAColor] {
        let found = matchedColors(lower)
        if found.count >= 2 { return Array(found.prefix(3)) }
        if found.count == 1 {
            // A single requested color stays solid when asked, else pairs into a
            // subtle gradient. Either way the requested color is honored.
            return wantsSolid(lower) ? [found[0]] : [found[0], Self.companion(for: found[0])]
        }
        return Self.defaultButtonPalette(for: style)
    }

    private func cornerRadius(for style: ButtonVisualStyle) -> Double {
        switch style {
        case .pill:           return 999
        case .glass:          return 18
        case .liquidGradient: return 16
        default:              return 14
        }
    }

    /// Honor explicit radius words/numbers: "radius 20", "rounded", "pill",
    /// "perfect radius", "sharp"/"square". Falls back to the style default.
    private func detectRadius(_ lower: String, style: ButtonVisualStyle) -> Double {
        if lower.contains("pill") || lower.contains("capsule")
            || lower.contains("perfect radius") || lower.contains("fully rounded") { return 999 }
        if lower.contains("radius"), let n = Self.firstInt(in: lower) { return min(60, Double(max(0, n))) }
        if lower.contains("rounded") || lower.contains("round") { return 22 }
        if lower.contains("sharp") || lower.contains("square") || lower.contains("köşeli") { return 2 }
        return cornerRadius(for: style)
    }

    static func firstInt(in text: String) -> Int? {
        var digits = ""
        for ch in text {
            if ch.isNumber { digits.append(ch) }
            else if !digits.isEmpty { break }
        }
        return Int(digits)
    }

    // MARK: Shared parsing

    /// Single accent (plus companions) for non-button components.
    private func detectColors(_ lower: String, kind: ComponentKind) -> [RGBAColor] {
        let found = matchedColors(lower)
        if !found.isEmpty { return Array(found.prefix(3)) }
        return [RGBAColor(0.20, 0.48, 0.95), RGBAColor(0.55, 0.30, 0.95)]
    }

    private func matchedColors(_ lower: String) -> [RGBAColor] {
        var found: [RGBAColor] = []
        for (keyword, color) in Self.namedColors where lower.contains(keyword) {
            if !found.contains(color) { found.append(color) }
        }
        return found
    }

    /// Extract a quoted label: "Sign In", 'Get Started', “Start”.
    private func detectLabel(in input: String) -> String? {
        let quoteChars: Set<Character> = ["\"", "'", "“", "”", "‘", "’"]
        var inside = false
        var current = ""
        for ch in input {
            if quoteChars.contains(ch) {
                if inside {
                    let trimmed = current.trimmingCharacters(in: .whitespaces)
                    if (1...40).contains(trimmed.count) { return trimmed }
                    current = ""
                }
                inside.toggle()
            } else if inside {
                current.append(ch)
            }
        }
        return nil
    }

    /// Parse a comma / "and" / "ve" separated list after "with" / "ile" / ":".
    private func parseItemTitles(from input: String) -> [String] {
        let separators = [" with ", " ile ", ": ", " containing ", " having "]
        let lower = input.lowercased()
        guard let sepRange = separators.compactMap({ lower.range(of: $0) }).min(by: { $0.lowerBound < $1.lowerBound })
        else { return [] }

        let tail = String(input[sepRange.upperBound...])
        let pieces = tail
            .replacingOccurrences(of: " and ", with: ",")
            .replacingOccurrences(of: " ve ", with: ",")
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: CharacterSet(charactersIn: " .!?\n\t\"'")) }
            .filter { (1...24).contains($0.count) }
        return Array(pieces.prefix(6))
    }

    // MARK: Icons

    static func icon(for title: String) -> String {
        let key = title.lowercased()
        for (keyword, symbol) in iconMap where key.contains(keyword) { return symbol }
        return "circle"
    }

    static let iconMap: [(String, String)] = [
        ("home", "house.fill"), ("ana", "house.fill"),
        ("search", "magnifyingglass"), ("ara", "magnifyingglass"),
        ("profile", "person.crop.circle"), ("profil", "person.crop.circle"), ("account", "person.crop.circle"), ("hesap", "person.crop.circle"),
        ("setting", "gearshape"), ("ayar", "gearshape"),
        ("notification", "bell"), ("bildirim", "bell"),
        ("privacy", "lock"), ("gizlilik", "lock"),
        ("about", "info.circle"), ("hakkında", "info.circle"),
        ("favorite", "heart"), ("favori", "heart"), ("like", "heart"),
        ("message", "message"), ("mesaj", "message"), ("chat", "message"),
        ("cart", "cart"), ("sepet", "cart"), ("shop", "bag"),
        ("camera", "camera"), ("kamera", "camera"),
        ("music", "music.note"), ("müzik", "music.note"),
        ("calendar", "calendar"), ("takvim", "calendar"),
        ("mail", "envelope"), ("posta", "envelope"),
        ("map", "map"), ("harita", "map"),
        ("library", "books.vertical"), ("file", "folder"), ("dosya", "folder"),
        ("photo", "photo"), ("foto", "photo"),
        ("explore", "safari"), ("keşfet", "safari")
    ]

    // MARK: Color palette

    static let namedColors: [(String, RGBAColor)] = [
        ("blue", RGBAColor(0.20, 0.48, 0.95)),   ("mavi", RGBAColor(0.20, 0.48, 0.95)),
        ("purple", RGBAColor(0.55, 0.30, 0.95)), ("mor", RGBAColor(0.55, 0.30, 0.95)),
        ("pink", RGBAColor(0.95, 0.30, 0.62)),   ("pembe", RGBAColor(0.95, 0.30, 0.62)),
        ("red", RGBAColor(0.95, 0.26, 0.28)),    ("kırmızı", RGBAColor(0.95, 0.26, 0.28)),
        ("orange", RGBAColor(0.98, 0.55, 0.20)), ("turuncu", RGBAColor(0.98, 0.55, 0.20)),
        ("yellow", RGBAColor(0.98, 0.82, 0.25)), ("sarı", RGBAColor(0.98, 0.82, 0.25)),
        ("green", RGBAColor(0.20, 0.78, 0.45)),  ("yeşil", RGBAColor(0.20, 0.78, 0.45)),
        ("teal", RGBAColor(0.15, 0.74, 0.70)),
        ("cyan", RGBAColor(0.25, 0.80, 0.95)),   ("camgöbeği", RGBAColor(0.25, 0.80, 0.95)),
        ("indigo", RGBAColor(0.35, 0.34, 0.84)),
        ("black", RGBAColor(0.11, 0.11, 0.13)),  ("siyah", RGBAColor(0.11, 0.11, 0.13))
    ]

    static func companion(for color: RGBAColor) -> RGBAColor {
        RGBAColor(
            min(1, color.blue * 0.9 + 0.1),
            min(1, color.red * 0.7 + 0.15),
            min(1, color.green * 0.9 + 0.1)
        )
    }

    static func defaultButtonPalette(for style: ButtonVisualStyle) -> [RGBAColor] {
        switch style {
        case .liquidGradient:
            return [RGBAColor(0.55, 0.30, 0.95), RGBAColor(0.20, 0.48, 0.95), RGBAColor(0.95, 0.30, 0.62)]
        case .neon:    return [RGBAColor(0.25, 0.85, 0.95)]
        case .glass:   return [RGBAColor(0.40, 0.55, 0.95)]
        case .filled:  return [RGBAColor(0.20, 0.48, 0.95), RGBAColor(0.55, 0.30, 0.95)]
        case .outline: return [RGBAColor(0.20, 0.48, 0.95)]
        case .pill:    return [RGBAColor(0.95, 0.30, 0.62), RGBAColor(0.98, 0.55, 0.20)]
        }
    }
}
