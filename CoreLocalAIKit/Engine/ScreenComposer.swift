//
//  ScreenComposer.swift
//  CoreLocalAIKit
//
//  Builds whole, multi-element screens (login, sign-up, forms, etc.) entirely
//  on-device — no Apple Intelligence required. It assembles a `UINode` tree from
//  a request that mentions several elements ("a login screen with a text box,
//  checkbox and button") so the panel renders a complete composed layout instead
//  of a single component.
//

import Foundation

public struct ScreenComposer: Sendable {

    public init() {}

    /// Compose a screen if the request describes a template or 2+ elements.
    /// Returns nil for single-component requests (handled by the catalog).
    public func compose(for input: String) -> FreeFormComponent? {
        let lower = input.lowercased()

        if let template = detectTemplate(lower) {
            let node = buildTemplate(template, accent: accent(in: lower))
            return finish(node, title: template.title, viewName: template.viewName)
        }

        let elements = orderedElements(in: lower)
        guard elements.count >= 2 else { return nil }
        let node = buildGeneric(elements, accent: accent(in: lower))
        return finish(node, title: "Composed Layout", viewName: "ComposedView")
    }

    private func finish(_ node: UINode, title: String, viewName: String) -> FreeFormComponent {
        FreeFormComponent(title: title, code: UINodeCodeWriter.code(for: node, viewName: viewName), node: node)
    }

    // MARK: Templates

    private enum Template {
        case login, signup, profile, settings

        var title: String {
            switch self {
            case .login:    return "Login Screen"
            case .signup:   return "Sign-Up Screen"
            case .profile:  return "Profile Screen"
            case .settings: return "Settings Screen"
            }
        }
        var viewName: String {
            switch self {
            case .login:    return "LoginScreen"
            case .signup:   return "SignUpScreen"
            case .profile:  return "ProfileScreen"
            case .settings: return "SettingsScreen"
            }
        }
    }

    private func detectTemplate(_ lower: String) -> Template? {
        if lower.contains("sign up") || lower.contains("signup") || lower.contains("register")
            || lower.contains("kayıt") || lower.contains("kaydol") { return .signup }
        if lower.contains("login") || lower.contains("log in") || lower.contains("sign in")
            || lower.contains("giriş") { return .login }
        if lower.contains("profile") || lower.contains("profil") { return .profile }
        if lower.contains("settings") || lower.contains("ayarlar") { return .settings }
        return nil
    }

    private func buildTemplate(_ template: Template, accent: RGBAColor) -> UINode {
        switch template {
        case .login:
            return card([
                icon("person.crop.circle.fill", accent),
                title("Welcome back"),
                subtitle("Sign in to continue"),
                field("Email"),
                field("Password"),
                checkbox("Remember me", accent),
                primaryButton("Sign In", accent)
            ])
        case .signup:
            return card([
                icon("person.badge.plus", accent),
                title("Create account"),
                subtitle("Sign up to get started"),
                field("Full name"),
                field("Email"),
                field("Password"),
                checkbox("I agree to the Terms", accent),
                primaryButton("Sign Up", accent)
            ])
        case .profile:
            return card([
                icon("person.crop.circle.fill", accent),
                title("Jane Appleseed"),
                subtitle("iOS Developer"),
                primaryButton("Follow", accent),
                field("Bio")
            ])
        case .settings:
            return card([
                title("Settings"),
                toggle("Notifications", accent),
                toggle("Dark Mode", accent),
                checkbox("Save history", accent),
                primaryButton("Done", accent)
            ])
        }
    }

    // MARK: Generic composition

    private enum Element: CaseIterable {
        case title, textField, checkbox, toggle, button, image, slider, label
    }

    private func orderedElements(in lower: String) -> [Element] {
        var hits: [(Element, Int)] = []
        for (element, keywords) in Self.elementKeywords {
            if let index = keywords.compactMap({ lower.range(of: $0)?.lowerBound })
                .min(by: { $0 < $1 }) {
                hits.append((element, lower.distance(from: lower.startIndex, to: index)))
            }
        }
        return hits.sorted { $0.1 < $1.1 }.map(\.0)
    }

    private static let elementKeywords: [(Element, [String])] = [
        (.title,     ["title", "heading", "başlık"]),
        (.textField, ["textbox", "text box", "textfield", "text field", "input", "email",
                      "password", "şifre", "parola", "giriş alanı", "metin kutusu"]),
        (.checkbox,  ["checkbox", "check box", "onay", "kabul", "hatırla", "remember"]),
        (.toggle,    ["toggle", "switch", "anahtar"]),
        (.button,    ["button", "buton", "düğme", "submit"]),
        (.image,     ["image", "logo", "avatar", "görsel", "resim", "icon", "simge"]),
        (.slider,    ["slider", "kaydırıcı", "sürgü"]),
        (.label,     ["label", "etiket"])
    ]

    private func buildGeneric(_ elements: [Element], accent: RGBAColor) -> UINode {
        let children: [UINode] = elements.map { element in
            switch element {
            case .title:     return title("Title")
            case .textField: return field("Text")
            case .checkbox:  return checkbox("Check this", accent)
            case .toggle:    return toggle("Toggle", accent)
            case .button:    return primaryButton("Continue", accent)
            case .image:     return icon("photo", accent)
            case .slider:    return UINode(type: "slider", text: "Value", modifiers: [.init("frame", value: 240)])
            case .label:     return UINode(type: "text", text: "Label")
            }
        }
        return card(children)
    }

    // MARK: Building blocks

    private func card(_ children: [UINode]) -> UINode {
        UINode(type: "vstack", spacing: 14,
               modifiers: [
                   .init("padding", value: 20),
                   .init("background", color: RGBAColor(0.95, 0.95, 0.97)),
                   .init("cornerRadius", value: 20)
               ],
               children: children)
    }

    private func icon(_ symbol: String, _ accent: RGBAColor) -> UINode {
        UINode(type: "image", systemImage: symbol,
               modifiers: [.init("font", text: "largeTitle"), .init("foreground", color: accent)])
    }

    private func title(_ text: String) -> UINode {
        UINode(type: "text", text: text, modifiers: [.init("font", text: "title2"), .init("bold")])
    }

    private func subtitle(_ text: String) -> UINode {
        UINode(type: "text", text: text,
               modifiers: [.init("font", text: "subheadline"), .init("foreground", color: RGBAColor(0.5, 0.5, 0.55))])
    }

    private func field(_ placeholder: String) -> UINode {
        UINode(type: "textfield", text: placeholder, modifiers: [.init("frame", value: 240)])
    }

    private func checkbox(_ text: String, _ accent: RGBAColor) -> UINode {
        UINode(type: "toggle", text: text, modifiers: [.init("frame", value: 240), .init("tint", color: accent)])
    }

    private func toggle(_ text: String, _ accent: RGBAColor) -> UINode {
        UINode(type: "toggle", text: text, modifiers: [.init("frame", value: 240), .init("tint", color: accent)])
    }

    private func primaryButton(_ text: String, _ accent: RGBAColor) -> UINode {
        UINode(type: "button", text: text,
               modifiers: [
                   .init("padding", value: 12),
                   .init("frame", value: 240),
                   .init("gradient", colors: [accent, ComponentGenerator.companion(for: accent)]),
                   .init("foreground", color: RGBAColor(1, 1, 1)),
                   .init("cornerRadius", value: 12),
                   .init("fontWeight", text: "semibold")
               ])
    }

    // MARK: Colors

    private func accent(in lower: String) -> RGBAColor {
        for (keyword, color) in ComponentGenerator.namedColors where lower.contains(keyword) {
            return color
        }
        return RGBAColor(0.20, 0.48, 0.95)
    }
}
