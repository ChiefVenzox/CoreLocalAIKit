//
//  UINodeView.swift
//  CoreLocalAIKit
//
//  Renders a `UINode` tree as a real, live SwiftUI view. This is the runtime
//  interpreter half of the declarative pipeline; `UINodeCodeWriter` is the
//  source-generating half, kept in sync with it.
//

import SwiftUI

struct UINodeView: View {
    let node: UINode
    var body: some View { Self.render(node) }

    @ViewBuilder
    static func render(_ node: UINode) -> some View {
        applyModifiers(baseView(node), modifiers: node.modifiers ?? [])
    }

    // MARK: Base views

    @ViewBuilder
    private static func baseView(_ node: UINode) -> AnyView {
        let children = node.children ?? []
        let spacing = node.spacing.map { CGFloat($0) }

        switch node.type.lowercased() {
        case "vstack":
            return AnyView(VStack(alignment: .leading, spacing: spacing ?? 8) { childViews(children) })
        case "hstack":
            return AnyView(HStack(spacing: spacing ?? 8) { childViews(children) })
        case "zstack":
            return AnyView(ZStack { childViews(children) })
        case "scroll", "scrollview":
            return AnyView(ScrollView { VStack(alignment: .leading, spacing: spacing ?? 8) { childViews(children) } })
        case "group":
            return AnyView(VStack(alignment: .leading, spacing: spacing ?? 8) { childViews(children) })

        case "text":
            return AnyView(Text(node.text ?? ""))
        case "label":
            return AnyView(Label(node.text ?? "", systemImage: node.systemImage ?? "circle"))
        case "image":
            // SF Symbols size best via `.font(...)`, so don't force-resize here.
            return AnyView(Image(systemName: node.systemImage ?? "questionmark").imageScale(.large))
        case "spacer":
            return AnyView(Spacer(minLength: spacing ?? 0))
        case "divider":
            return AnyView(Divider())

        case "button":
            return AnyView(Button(action: {}) {
                if children.isEmpty { Text(node.text ?? "Button") } else { childViews(children) }
            }.buttonStyle(.plain))

        case "toggle":
            return AnyView(InterpretedToggle(title: node.text ?? "Toggle"))
        case "slider":
            return AnyView(InterpretedSlider(title: node.text))
        case "progress":
            return AnyView(ProgressView(value: 0.6) { if let t = node.text { Text(t) } })
        case "textfield":
            return AnyView(InterpretedTextField(placeholder: node.text ?? "Type here…"))

        case "rectangle":
            return AnyView(Rectangle().frame(height: 60))
        case "roundedrectangle", "roundedrect":
            return AnyView(RoundedRectangle(cornerRadius: 12, style: .continuous).frame(height: 60))
        case "circle":
            return AnyView(Circle().frame(width: 48, height: 48))
        case "capsule":
            return AnyView(Capsule().frame(height: 36))

        default:
            // Unknown node: degrade gracefully to its children or its text.
            if !children.isEmpty {
                return AnyView(VStack(alignment: .leading, spacing: spacing ?? 8) { childViews(children) })
            }
            return AnyView(Text(node.text ?? node.type))
        }
    }

    @ViewBuilder
    private static func childViews(_ children: [UINode]) -> some View {
        ForEach(Array(children.enumerated()), id: \.offset) { _, child in
            render(child)
        }
    }

    // MARK: Modifiers

    private static func applyModifiers(_ view: AnyView, modifiers: [UIMod]) -> AnyView {
        var result = view
        for mod in modifiers {
            result = apply(mod, to: result)
        }
        return result
    }

    private static func apply(_ mod: UIMod, to view: AnyView) -> AnyView {
        switch mod.name.lowercased() {
        case "padding":
            return AnyView(view.padding(mod.value.map { CGFloat($0) } ?? 12))
        case "foreground", "foregroundcolor", "foregroundstyle", "fill", "tint":
            guard let c = mod.color else { return view }
            return AnyView(view.foregroundStyle(Color(c)).tint(Color(c)))
        case "background":
            guard let c = mod.color else { return view }
            return AnyView(view.background(Color(c)))
        case "gradient", "gradientbackground":
            let colors = (mod.colors ?? []).map(Color.init)
            guard colors.count >= 1 else { return view }
            return AnyView(view.background(
                LinearGradient(colors: colors.count == 1 ? [colors[0], colors[0]] : colors,
                               startPoint: .topLeading, endPoint: .bottomTrailing)))
        case "cornerradius", "clip":
            let r = CGFloat(mod.value ?? 12)
            return AnyView(view.clipShape(RoundedRectangle(cornerRadius: r, style: .continuous)))
        case "font":
            return AnyView(view.font(Self.font(named: mod.text)))
        case "fontweight", "weight":
            return AnyView(view.fontWeight(Self.weight(named: mod.text)))
        case "bold":
            return AnyView(view.fontWeight(.bold))
        case "frame":
            return AnyView(view.frame(width: mod.value.map { CGFloat($0) },
                                      height: mod.value2.map { CGFloat($0) }))
        case "width":
            return AnyView(view.frame(width: mod.value.map { CGFloat($0) }))
        case "height":
            return AnyView(view.frame(height: mod.value.map { CGFloat($0) }))
        case "shadow":
            return AnyView(view.shadow(color: mod.color.map(Color.init) ?? .black.opacity(0.2),
                                       radius: CGFloat(mod.value ?? 8), y: 4))
        case "opacity":
            return AnyView(view.opacity(mod.value ?? 1))
        default:
            return view
        }
    }

    static func font(named name: String?) -> Font {
        switch (name ?? "body").lowercased() {
        case "largetitle": return .largeTitle
        case "title":      return .title
        case "title2":     return .title2
        case "title3":     return .title3
        case "headline":   return .headline
        case "subheadline":return .subheadline
        case "callout":    return .callout
        case "caption":    return .caption
        case "caption2":   return .caption2
        case "footnote":   return .footnote
        default:           return .body
        }
    }

    static func weight(named name: String?) -> Font.Weight {
        switch (name ?? "regular").lowercased() {
        case "bold":     return .bold
        case "semibold": return .semibold
        case "medium":   return .medium
        case "heavy":    return .heavy
        case "light":    return .light
        case "thin":     return .thin
        default:         return .regular
        }
    }
}

// MARK: - Interactive leaves (need local state)

private struct InterpretedToggle: View {
    let title: String
    @State private var isOn = true
    var body: some View { Toggle(title, isOn: $isOn).toggleStyle(.switch) }
}

private struct InterpretedSlider: View {
    let title: String?
    @State private var value = 0.5
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if let title { Text(title).font(.subheadline) }
            Slider(value: $value)
        }
    }
}

private struct InterpretedTextField: View {
    let placeholder: String
    @State private var text = ""
    var body: some View {
        TextField(placeholder, text: $text).textFieldStyle(.roundedBorder)
    }
}
