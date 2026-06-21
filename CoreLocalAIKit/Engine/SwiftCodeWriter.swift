//
//  SwiftCodeWriter.swift
//  CoreLocalAIKit
//
//  Renders a `ComponentSpec` into standalone, copy-paste SwiftUI source code,
//  for every supported component kind. The generated code is kept visually in
//  sync with the live previews in `GeneratedComponentView`, so what the
//  developer sees equals what they paste.
//

import Foundation

enum SwiftCodeWriter {

    static func code(for spec: ComponentSpec) -> String {
        switch spec.kind {
        case .button:         return button(spec)
        case .toggle:         return toggle(spec)
        case .checklist:      return checklist(spec)
        case .tabBar:         return tabBar(spec)
        case .navigationList: return navigationList(spec)
        case .card:           return card(spec)
        case .textField:      return textField(spec)
        case .segmented:      return segmented(spec)
        case .slider:         return slider(spec)
        case .progress:       return progress(spec)
        }
    }

    // MARK: Buttons

    private static func button(_ spec: ComponentSpec) -> String {
        let base: String
        switch spec.buttonStyle {
        case .liquidGradient: base = liquidGradient(spec)
        case .glass:          base = glass(spec)
        case .neon:           base = neon(spec)
        case .filled:         base = filled(spec)
        case .outline:        base = outline(spec)
        case .pill:           base = pill(spec)
        }
        return decorate(base, spec: spec)
    }

    /// Inject hover (scale + onHover) and glow (shadow) into a button's source,
    /// matching what `ButtonPreview` renders.
    private static func decorate(_ code: String, spec: ComponentSpec) -> String {
        guard spec.hover || spec.glow else { return code }
        var out = code

        if spec.hover {
            out = out.replacingOccurrences(
                of: "var action: () -> Void = {}",
                with: "var action: () -> Void = {}\n    @State private var isHovering = false")
        }

        var mods: [String] = []
        if spec.glow {
            mods.append("        .shadow(color: \(colorLiteral(spec.accent)).opacity(0.6), radius: 18)")
        }
        if spec.hover {
            mods.append("        .scaleEffect(isHovering ? 1.05 : 1.0)")
            mods.append("        .animation(.easeInOut(duration: 0.15), value: isHovering)")
            mods.append("        .onHover { isHovering = $0 }")
        }

        let closing = "\n    }\n}"
        if let range = out.range(of: closing, options: .backwards) {
            out.replaceSubrange(range, with: "\n" + mods.joined(separator: "\n") + closing)
        }
        return out
    }

    private static func liquidGradient(_ spec: ComponentSpec) -> String {
        """
        import SwiftUI

        struct LiquidGradientButton: View {
            var title: String = "\(escaped(spec.label))"
            var action: () -> Void = {}

            @State private var animate = false

        \(colorsArray(spec.colors))

            var body: some View {
                Button(action: action) {
                    Text(title)
                        .font(.headline.weight(.semibold))
                        .foregroundStyle(\(colorLiteral(spec.textColor)))
                        .padding(.horizontal, 28)
                        .padding(.vertical, 14)
                }
                .buttonStyle(.plain)
                .background {
                    LinearGradient(
                        colors: colors + colors.reversed(),
                        startPoint: animate ? .topLeading : .bottomTrailing,
                        endPoint: animate ? .bottomTrailing : .topLeading
                    )
                    .hueRotation(.degrees(animate ? 16 : -16))
                }
                .clipShape(RoundedRectangle(cornerRadius: \(radius(spec)), style: .continuous))
                .shadow(color: colors[0].opacity(0.45), radius: 14, y: 8)
                .onAppear {
                    withAnimation(.easeInOut(duration: 3).repeatForever(autoreverses: true)) {
                        animate = true
                    }
                }
            }
        }
        """
    }

    private static func glass(_ spec: ComponentSpec) -> String {
        """
        import SwiftUI

        struct GlassButton: View {
            var title: String = "\(escaped(spec.label))"
            var action: () -> Void = {}

            private let tint = \(colorLiteral(spec.accent))

            var body: some View {
                Button(action: action) {
                    Text(title)
                        .font(.headline)
                        .foregroundStyle(.primary)
                        .padding(.horizontal, 26)
                        .padding(.vertical, 13)
                }
                .buttonStyle(.plain)
                .background(.ultraThinMaterial)
                .background(tint.opacity(0.25))
                .clipShape(RoundedRectangle(cornerRadius: \(radius(spec)), style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: \(radius(spec)), style: .continuous)
                        .strokeBorder(.white.opacity(0.25), lineWidth: 1)
                )
                .shadow(color: .black.opacity(0.15), radius: 10, y: 5)
            }
        }
        """
    }

    private static func neon(_ spec: ComponentSpec) -> String {
        """
        import SwiftUI

        struct NeonButton: View {
            var title: String = "\(escaped(spec.label))"
            var action: () -> Void = {}

            @State private var pulse = false
            private let accent = \(colorLiteral(spec.accent))

            var body: some View {
                Button(action: action) {
                    Text(title)
                        .font(.headline.weight(.bold))
                        .foregroundStyle(accent)
                        .padding(.horizontal, 26)
                        .padding(.vertical, 13)
                }
                .buttonStyle(.plain)
                .background(
                    RoundedRectangle(cornerRadius: \(radius(spec)), style: .continuous)
                        .fill(accent.opacity(0.08))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: \(radius(spec)), style: .continuous)
                        .strokeBorder(accent, lineWidth: 2)
                )
                .shadow(color: accent.opacity(pulse ? 0.9 : 0.35), radius: pulse ? 16 : 7)
                .onAppear {
                    withAnimation(.easeInOut(duration: 1.4).repeatForever(autoreverses: true)) {
                        pulse = true
                    }
                }
            }
        }
        """
    }

    private static func filled(_ spec: ComponentSpec) -> String {
        """
        import SwiftUI

        struct GradientButton: View {
            var title: String = "\(escaped(spec.label))"
            var action: () -> Void = {}

        \(colorsArray(spec.colors))

            var body: some View {
                Button(action: action) {
                    Text(title)
                        .font(.headline.weight(.semibold))
                        .foregroundStyle(\(colorLiteral(spec.textColor)))
                        .padding(.horizontal, 26)
                        .padding(.vertical, 13)
                }
                .buttonStyle(.plain)
                .background(
                    LinearGradient(colors: colors, startPoint: .leading, endPoint: .trailing)
                )
                .clipShape(RoundedRectangle(cornerRadius: \(radius(spec)), style: .continuous))
                .shadow(color: colors[0].opacity(0.4), radius: 10, y: 5)
            }
        }
        """
    }

    private static func outline(_ spec: ComponentSpec) -> String {
        """
        import SwiftUI

        struct OutlineButton: View {
            var title: String = "\(escaped(spec.label))"
            var action: () -> Void = {}

            private let accent = \(colorLiteral(spec.accent))

            var body: some View {
                Button(action: action) {
                    Text(title)
                        .font(.headline.weight(.medium))
                        .foregroundStyle(accent)
                        .padding(.horizontal, 26)
                        .padding(.vertical, 12)
                }
                .buttonStyle(.plain)
                .overlay(
                    RoundedRectangle(cornerRadius: \(radius(spec)), style: .continuous)
                        .strokeBorder(accent, lineWidth: 1.5)
                )
            }
        }
        """
    }

    private static func pill(_ spec: ComponentSpec) -> String {
        """
        import SwiftUI

        struct PillButton: View {
            var title: String = "\(escaped(spec.label))"
            var action: () -> Void = {}

        \(colorsArray(spec.colors))

            var body: some View {
                Button(action: action) {
                    Text(title)
                        .font(.headline.weight(.semibold))
                        .foregroundStyle(\(colorLiteral(spec.textColor)))
                        .padding(.horizontal, 30)
                        .padding(.vertical, 14)
                }
                .buttonStyle(.plain)
                .background(
                    LinearGradient(colors: colors, startPoint: .leading, endPoint: .trailing)
                )
                .clipShape(Capsule())
                .shadow(color: colors[0].opacity(0.4), radius: 10, y: 5)
            }
        }
        """
    }

    // MARK: Toggle

    private static func toggle(_ spec: ComponentSpec) -> String {
        """
        import SwiftUI

        struct StyledToggle: View {
            @State private var isOn = true
            private let accent = \(colorLiteral(spec.accent))

            var body: some View {
                Toggle("\(escaped(spec.label))", isOn: $isOn)
                    .toggleStyle(.switch)
                    .tint(accent)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .frame(maxWidth: 300)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(Color.primary.opacity(0.06))
                    )
            }
        }
        """
    }

    // MARK: Checklist

    private static func checklist(_ spec: ComponentSpec) -> String {
        let items = spec.items.map {
            "        ChecklistItem(title: \"\(escaped($0.title))\", isDone: \($0.isOn))"
        }.joined(separator: ",\n")
        return """
        import SwiftUI

        struct ChecklistItem: Identifiable {
            let id = UUID()
            var title: String
            var isDone: Bool
        }

        struct ChecklistView: View {
            @State private var items: [ChecklistItem] = [
        \(items)
            ]
            private let accent = \(colorLiteral(spec.accent))

            var body: some View {
                VStack(spacing: 0) {
                    ForEach($items) { $item in
                        HStack(spacing: 10) {
                            Image(systemName: item.isDone ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(item.isDone ? accent : Color.secondary)
                            Text(item.title)
                                .strikethrough(item.isDone)
                                .foregroundStyle(item.isDone ? Color.secondary : Color.primary)
                            Spacer()
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 11)
                        .contentShape(Rectangle())
                        .onTapGesture { item.isDone.toggle() }
                        if item.id != items.last?.id { Divider() }
                    }
                }
                .frame(maxWidth: 320)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Color.primary.opacity(0.06))
                )
            }
        }
        """
    }

    // MARK: Tab bar

    private static func tabBar(_ spec: ComponentSpec) -> String {
        let tabs = spec.items.map {
            "        (\"\(escaped($0.title))\", \"\($0.systemImage ?? "circle")\")"
        }.joined(separator: ",\n")
        return """
        import SwiftUI

        struct CustomTabBar: View {
            @State private var selection = 0
            private let tabs: [(title: String, icon: String)] = [
        \(tabs)
            ]
            private let accent = \(colorLiteral(spec.accent))

            var body: some View {
                HStack {
                    ForEach(tabs.indices, id: \\.self) { index in
                        Button {
                            selection = index
                        } label: {
                            VStack(spacing: 4) {
                                Image(systemName: tabs[index].icon)
                                    .font(.system(size: 18))
                                Text(tabs[index].title)
                                    .font(.caption2)
                            }
                            .frame(maxWidth: .infinity)
                            .foregroundStyle(selection == index ? accent : Color.secondary)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.vertical, 10)
                .frame(maxWidth: 360)
                .background(.regularMaterial)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(Color.primary.opacity(0.08), lineWidth: 1)
                )
            }
        }
        """
    }

    // MARK: Navigation list

    private static func navigationList(_ spec: ComponentSpec) -> String {
        let rows = spec.items.map {
            "        (\"\(escaped($0.title))\", \"\($0.systemImage ?? "circle")\")"
        }.joined(separator: ",\n")
        return """
        import SwiftUI

        struct NavigationListView: View {
            private let rows: [(title: String, icon: String)] = [
        \(rows)
            ]

            var body: some View {
                NavigationStack {
                    List {
                        ForEach(rows, id: \\.title) { row in
                            NavigationLink {
                                Text(row.title)
                            } label: {
                                Label(row.title, systemImage: row.icon)
                            }
                        }
                    }
                    .navigationTitle("\(escaped(spec.label))")
                }
                .frame(minWidth: 280, minHeight: 260)
            }
        }
        """
    }

    // MARK: Card

    private static func card(_ spec: ComponentSpec) -> String {
        let subtitle = spec.items.first?.title ?? "A short supporting description goes here."
        let cardColors = spec.colors.count >= 2
            ? Array(spec.colors.prefix(2))
            : [spec.accent, ComponentGenerator.companion(for: spec.accent)]
        return """
        import SwiftUI

        struct InfoCard: View {
            var title = "\(escaped(spec.label))"
            var subtitle = "\(escaped(subtitle))"

        \(colorsArray(cardColors))

            var body: some View {
                VStack(alignment: .leading, spacing: 10) {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing))
                        .frame(height: 90)
                    Text(title).font(.headline)
                    Text(subtitle).font(.subheadline).foregroundStyle(.secondary)
                }
                .padding(16)
                .frame(maxWidth: 300, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(Color.primary.opacity(0.06))
                )
            }
        }
        """
    }

    // MARK: Text field

    private static func textField(_ spec: ComponentSpec) -> String {
        """
        import SwiftUI

        struct StyledTextField: View {
            @State private var text = ""
            private let accent = \(colorLiteral(spec.accent))

            var body: some View {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(.secondary)
                    TextField("\(escaped(spec.label))", text: $text)
                        .textFieldStyle(.plain)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .frame(maxWidth: 280)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(Color.primary.opacity(0.06))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(accent.opacity(0.4), lineWidth: 1)
                )
            }
        }
        """
    }

    // MARK: Segmented

    private static func segmented(_ spec: ComponentSpec) -> String {
        let options = spec.items.map { "\"\(escaped($0.title))\"" }.joined(separator: ", ")
        return """
        import SwiftUI

        struct SegmentedControlView: View {
            @State private var selection = 0
            private let options = [\(options)]

            var body: some View {
                Picker("", selection: $selection) {
                    ForEach(options.indices, id: \\.self) { index in
                        Text(options[index]).tag(index)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(maxWidth: 280)
            }
        }
        """
    }

    // MARK: Slider

    private static func slider(_ spec: ComponentSpec) -> String {
        """
        import SwiftUI

        struct StyledSlider: View {
            @State private var value = 0.5
            private let accent = \(colorLiteral(spec.accent))

            var body: some View {
                VStack(alignment: .leading, spacing: 8) {
                    Text("\(escaped(spec.label))").font(.subheadline)
                    Slider(value: $value).tint(accent)
                }
                .padding(16)
                .frame(maxWidth: 280)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Color.primary.opacity(0.06))
                )
            }
        }
        """
    }

    // MARK: Progress

    private static func progress(_ spec: ComponentSpec) -> String {
        """
        import SwiftUI

        struct ProgressBarView: View {
            @State private var progress = 0.65
            private let accent = \(colorLiteral(spec.accent))

            var body: some View {
                VStack(alignment: .leading, spacing: 8) {
                    Text("\(escaped(spec.label))").font(.subheadline)
                    ProgressView(value: progress).tint(accent)
                }
                .padding(16)
                .frame(maxWidth: 280)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Color.primary.opacity(0.06))
                )
            }
        }
        """
    }

    // MARK: Formatting helpers

    private static func escaped(_ text: String) -> String {
        text.replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
    }

    private static func radius(_ spec: ComponentSpec) -> String {
        // A large radius clamps to a capsule at render time, matching the preview.
        String(Int(min(spec.cornerRadius, 999).rounded()))
    }

    private static func colorLiteral(_ c: RGBAColor) -> String {
        let r = fmt(c.red), g = fmt(c.green), b = fmt(c.blue)
        if c.opacity < 0.999 {
            return "Color(red: \(r), green: \(g), blue: \(b), opacity: \(fmt(c.opacity)))"
        }
        return "Color(red: \(r), green: \(g), blue: \(b))"
    }

    private static func colorsArray(_ colors: [RGBAColor]) -> String {
        let entries = colors.map { "        " + colorLiteral($0) }.joined(separator: ",\n")
        return "    private let colors: [Color] = [\n\(entries)\n    ]"
    }

    private static func fmt(_ value: Double) -> String {
        String(format: "%.2f", value)
    }
}
