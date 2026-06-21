//
//  UINodeCodeWriter.swift
//  CoreLocalAIKit
//
//  Serializes a `UINode` tree into standalone SwiftUI source, kept in sync with
//  the live interpreter in `UINodeView`. Same tree in, matching view + code out.
//

import Foundation

enum UINodeCodeWriter {

    /// Wrap the node tree in a reusable `View` struct.
    static func code(for node: UINode, viewName: String = "GeneratedView") -> String {
        let body = lines(for: node, indent: 2).joined(separator: "\n")
        return """
        import SwiftUI

        struct \(viewName): View {
            var body: some View {
        \(body)
            }
        }
        """
    }

    // MARK: Recursive emission

    private static func lines(for node: UINode, indent: Int) -> [String] {
        var out = baseLines(for: node, indent: indent)
        for mod in node.modifiers ?? [] {
            if let line = modifierLine(mod) {
                out.append(pad(indent + 1) + line)
            }
        }
        return out
    }

    private static func baseLines(for node: UINode, indent: Int) -> [String] {
        let p = pad(indent)
        let children = node.children ?? []
        let spacing = node.spacing

        switch node.type.lowercased() {
        case "vstack":
            return container("VStack(alignment: .leading, spacing: \(num(spacing ?? 8)))", children, indent)
        case "hstack":
            return container("HStack(spacing: \(num(spacing ?? 8)))", children, indent)
        case "zstack":
            return container("ZStack", children, indent)
        case "group":
            return container("VStack(alignment: .leading, spacing: \(num(spacing ?? 8)))", children, indent)
        case "scroll", "scrollview":
            var lines = [p + "ScrollView {"]
            lines += container("VStack(alignment: .leading, spacing: \(num(spacing ?? 8)))", children, indent + 1)
            lines.append(p + "}")
            return lines

        case "text":
            return [p + "Text(\"\(escaped(node.text ?? ""))\")"]
        case "label":
            return [p + "Label(\"\(escaped(node.text ?? ""))\", systemImage: \"\(node.systemImage ?? "circle")\")"]
        case "image":
            return [
                p + "Image(systemName: \"\(node.systemImage ?? "questionmark")\")",
                pad(indent + 1) + ".imageScale(.large)"
            ]
        case "spacer":
            return [p + "Spacer()"]
        case "divider":
            return [p + "Divider()"]

        case "button":
            if children.isEmpty {
                return [
                    p + "Button(\"\(escaped(node.text ?? "Button"))\") { }",
                    pad(indent + 1) + ".buttonStyle(.plain)"
                ]
            }
            var lines = [p + "Button(action: {}) {"]
            lines += children.flatMap { self.lines(for: $0, indent: indent + 1) }
            lines.append(p + "}")
            lines.append(pad(indent + 1) + ".buttonStyle(.plain)")
            return lines

        case "toggle":
            return [p + "Toggle(\"\(escaped(node.text ?? "Toggle"))\", isOn: .constant(true))"]
        case "slider":
            return [p + "Slider(value: .constant(0.5))"]
        case "progress":
            if let t = node.text {
                return [p + "ProgressView(value: 0.6) { Text(\"\(escaped(t))\") }"]
            }
            return [p + "ProgressView(value: 0.6)"]
        case "textfield":
            return [p + "TextField(\"\(escaped(node.text ?? "Type here…"))\", text: .constant(\"\"))"]

        case "rectangle":
            return [p + "Rectangle()", pad(indent + 1) + ".frame(height: 60)"]
        case "roundedrectangle", "roundedrect":
            return [p + "RoundedRectangle(cornerRadius: 12, style: .continuous)", pad(indent + 1) + ".frame(height: 60)"]
        case "circle":
            return [p + "Circle()", pad(indent + 1) + ".frame(width: 48, height: 48)"]
        case "capsule":
            return [p + "Capsule()", pad(indent + 1) + ".frame(height: 36)"]

        default:
            if !children.isEmpty {
                return container("VStack(alignment: .leading, spacing: \(num(spacing ?? 8)))", children, indent)
            }
            return [p + "Text(\"\(escaped(node.text ?? node.type))\")"]
        }
    }

    private static func container(_ constructor: String, _ children: [UINode], _ indent: Int) -> [String] {
        let p = pad(indent)
        var lines = [p + constructor + " {"]
        lines += children.flatMap { self.lines(for: $0, indent: indent + 1) }
        lines.append(p + "}")
        return lines
    }

    // MARK: Modifiers

    private static func modifierLine(_ mod: UIMod) -> String? {
        switch mod.name.lowercased() {
        case "padding":
            return mod.value.map { ".padding(\(num($0)))" } ?? ".padding()"
        case "foreground", "foregroundcolor", "foregroundstyle", "fill", "tint":
            return mod.color.map { ".foregroundStyle(\(colorLiteral($0)))" }
        case "background":
            return mod.color.map { ".background(\(colorLiteral($0)))" }
        case "gradient", "gradientbackground":
            guard let colors = mod.colors, !colors.isEmpty else { return nil }
            let list = colors.map(colorLiteral).joined(separator: ", ")
            return ".background(LinearGradient(colors: [\(list)], startPoint: .topLeading, endPoint: .bottomTrailing))"
        case "cornerradius", "clip":
            return ".clipShape(RoundedRectangle(cornerRadius: \(num(mod.value ?? 12)), style: .continuous))"
        case "font":
            return ".font(.\(fontCase(mod.text)))"
        case "fontweight", "weight":
            return ".fontWeight(.\(weightCase(mod.text)))"
        case "bold":
            return ".fontWeight(.bold)"
        case "frame":
            var args: [String] = []
            if let w = mod.value { args.append("width: \(num(w))") }
            if let h = mod.value2 { args.append("height: \(num(h))") }
            return args.isEmpty ? nil : ".frame(\(args.joined(separator: ", ")))"
        case "width":
            return mod.value.map { ".frame(width: \(num($0)))" }
        case "height":
            return mod.value.map { ".frame(height: \(num($0)))" }
        case "shadow":
            let color = mod.color.map(colorLiteral) ?? "Color.black.opacity(0.2)"
            return ".shadow(color: \(color), radius: \(num(mod.value ?? 8)), y: 4)"
        case "opacity":
            return mod.value.map { ".opacity(\(num($0)))" }
        default:
            return nil
        }
    }

    // MARK: Helpers

    private static func pad(_ indent: Int) -> String { String(repeating: " ", count: indent * 4) }

    private static func escaped(_ text: String) -> String {
        text.replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
    }

    private static func num(_ value: Double) -> String {
        value == value.rounded() ? String(Int(value)) : String(format: "%.1f", value)
    }

    private static func colorLiteral(_ c: RGBAColor) -> String {
        let r = String(format: "%.2f", c.red)
        let g = String(format: "%.2f", c.green)
        let b = String(format: "%.2f", c.blue)
        if c.opacity < 0.999 {
            return "Color(red: \(r), green: \(g), blue: \(b), opacity: \(String(format: "%.2f", c.opacity)))"
        }
        return "Color(red: \(r), green: \(g), blue: \(b))"
    }

    private static func fontCase(_ name: String?) -> String {
        let valid = ["largetitle": "largeTitle", "title": "title", "title2": "title2", "title3": "title3",
                     "headline": "headline", "subheadline": "subheadline", "callout": "callout",
                     "caption": "caption", "caption2": "caption2", "footnote": "footnote", "body": "body"]
        return valid[(name ?? "body").lowercased()] ?? "body"
    }

    private static func weightCase(_ name: String?) -> String {
        let valid = ["bold", "semibold", "medium", "heavy", "light", "thin", "regular"]
        let lower = (name ?? "regular").lowercased()
        return valid.contains(lower) ? lower : "regular"
    }
}
