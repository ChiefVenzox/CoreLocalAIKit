//
//  GeneratedComponentView.swift
//  CoreLocalAIKit
//
//  Renders a `ComponentSpec` as a real, live SwiftUI view for every supported
//  component kind. These previews are kept visually in sync with the code
//  emitted by `SwiftCodeWriter`, so the preview the developer sees matches the
//  snippet they copy.
//

import SwiftUI

extension Color {
    init(_ rgba: RGBAColor) {
        self.init(.sRGB, red: rgba.red, green: rgba.green, blue: rgba.blue, opacity: rgba.opacity)
    }
}

/// Dispatches to the right live preview for a spec.
struct GeneratedComponentView: View {
    let spec: ComponentSpec

    var body: some View {
        switch spec.kind {
        case .button:         ButtonPreview(spec: spec)
        case .toggle:         TogglePreview(spec: spec)
        case .checklist:      ChecklistPreview(spec: spec)
        case .tabBar:         TabBarPreview(spec: spec)
        case .navigationList: NavigationListPreview(spec: spec)
        case .card:           CardPreview(spec: spec)
        case .textField:      TextFieldPreview(spec: spec)
        case .segmented:      SegmentedPreview(spec: spec)
        case .slider:         SliderPreview(spec: spec)
        case .progress:       ProgressPreview(spec: spec)
        }
    }
}

// MARK: - Buttons

private struct ButtonPreview: View {
    let spec: ComponentSpec
    @State private var hovering = false

    var body: some View {
        styled
            .scaleEffect(spec.hover && hovering ? 1.05 : 1.0)
            .animation(.easeInOut(duration: 0.15), value: hovering)
            .shadow(color: spec.glow ? Color(spec.accent).opacity(0.6) : .clear,
                    radius: spec.glow ? 18 : 0)
            .onHover { if spec.hover { hovering = $0 } }
    }

    @ViewBuilder private var styled: some View {
        switch spec.buttonStyle {
        case .liquidGradient: LiquidGradientButtonPreview(spec: spec)
        case .glass:          GlassButtonPreview(spec: spec)
        case .neon:           NeonButtonPreview(spec: spec)
        case .filled:         FilledButtonPreview(spec: spec)
        case .outline:        OutlineButtonPreview(spec: spec)
        case .pill:           PillButtonPreview(spec: spec)
        }
    }
}

private struct LiquidGradientButtonPreview: View {
    let spec: ComponentSpec
    @State private var animate = false
    private var colors: [Color] { spec.colors.map(Color.init) }

    var body: some View {
        Button { } label: {
            Text(spec.label)
                .font(.headline.weight(.semibold))
                .foregroundStyle(Color(spec.textColor))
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
        .clipShape(RoundedRectangle(cornerRadius: spec.cornerRadius, style: .continuous))
        .shadow(color: (colors.first ?? .clear).opacity(0.45), radius: 14, y: 8)
        .onAppear {
            withAnimation(.easeInOut(duration: 3).repeatForever(autoreverses: true)) {
                animate = true
            }
        }
    }
}

private struct GlassButtonPreview: View {
    let spec: ComponentSpec
    private var tint: Color { Color(spec.accent) }

    var body: some View {
        Button { } label: {
            Text(spec.label)
                .font(.headline)
                .foregroundStyle(.primary)
                .padding(.horizontal, 26)
                .padding(.vertical, 13)
        }
        .buttonStyle(.plain)
        .background(.ultraThinMaterial)
        .background(tint.opacity(0.25))
        .clipShape(RoundedRectangle(cornerRadius: spec.cornerRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: spec.cornerRadius, style: .continuous)
                .strokeBorder(.white.opacity(0.25), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.15), radius: 10, y: 5)
    }
}

private struct NeonButtonPreview: View {
    let spec: ComponentSpec
    @State private var pulse = false
    private var accent: Color { Color(spec.accent) }

    var body: some View {
        Button { } label: {
            Text(spec.label)
                .font(.headline.weight(.bold))
                .foregroundStyle(accent)
                .padding(.horizontal, 26)
                .padding(.vertical, 13)
        }
        .buttonStyle(.plain)
        .background(
            RoundedRectangle(cornerRadius: spec.cornerRadius, style: .continuous)
                .fill(accent.opacity(0.08))
        )
        .overlay(
            RoundedRectangle(cornerRadius: spec.cornerRadius, style: .continuous)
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

private struct FilledButtonPreview: View {
    let spec: ComponentSpec
    private var colors: [Color] { spec.colors.map(Color.init) }

    var body: some View {
        Button { } label: {
            Text(spec.label)
                .font(.headline.weight(.semibold))
                .foregroundStyle(Color(spec.textColor))
                .padding(.horizontal, 26)
                .padding(.vertical, 13)
        }
        .buttonStyle(.plain)
        .background(LinearGradient(colors: colors, startPoint: .leading, endPoint: .trailing))
        .clipShape(RoundedRectangle(cornerRadius: spec.cornerRadius, style: .continuous))
        .shadow(color: (colors.first ?? .clear).opacity(0.4), radius: 10, y: 5)
    }
}

private struct OutlineButtonPreview: View {
    let spec: ComponentSpec
    private var accent: Color { Color(spec.accent) }

    var body: some View {
        Button { } label: {
            Text(spec.label)
                .font(.headline.weight(.medium))
                .foregroundStyle(accent)
                .padding(.horizontal, 26)
                .padding(.vertical, 12)
        }
        .buttonStyle(.plain)
        .overlay(
            RoundedRectangle(cornerRadius: spec.cornerRadius, style: .continuous)
                .strokeBorder(accent, lineWidth: 1.5)
        )
    }
}

private struct PillButtonPreview: View {
    let spec: ComponentSpec
    private var colors: [Color] { spec.colors.map(Color.init) }

    var body: some View {
        Button { } label: {
            Text(spec.label)
                .font(.headline.weight(.semibold))
                .foregroundStyle(Color(spec.textColor))
                .padding(.horizontal, 30)
                .padding(.vertical, 14)
        }
        .buttonStyle(.plain)
        .background(LinearGradient(colors: colors, startPoint: .leading, endPoint: .trailing))
        .clipShape(Capsule())
        .shadow(color: (colors.first ?? .clear).opacity(0.4), radius: 10, y: 5)
    }
}

// MARK: - Toggle

private struct TogglePreview: View {
    let spec: ComponentSpec
    @State private var isOn = true

    var body: some View {
        Toggle(spec.label, isOn: $isOn)
            .toggleStyle(.switch)
            .tint(Color(spec.accent))
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .frame(maxWidth: 300)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color.primary.opacity(0.06))
            )
    }
}

// MARK: - Checklist

private struct ChecklistPreview: View {
    let spec: ComponentSpec
    @State private var states: [Bool]

    init(spec: ComponentSpec) {
        self.spec = spec
        _states = State(initialValue: spec.items.map(\.isOn))
    }

    private var accent: Color { Color(spec.accent) }

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(spec.items.enumerated()), id: \.offset) { index, item in
                HStack(spacing: 10) {
                    Image(systemName: isDone(index) ? "checkmark.circle.fill" : "circle")
                        .foregroundStyle(isDone(index) ? accent : Color.secondary)
                    Text(item.title)
                        .strikethrough(isDone(index))
                        .foregroundStyle(isDone(index) ? Color.secondary : Color.primary)
                    Spacer()
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 11)
                .contentShape(Rectangle())
                .onTapGesture { toggle(index) }
                if index != spec.items.count - 1 { Divider() }
            }
        }
        .frame(maxWidth: 320)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color.primary.opacity(0.06))
        )
    }

    private func isDone(_ index: Int) -> Bool { states.indices.contains(index) && states[index] }
    private func toggle(_ index: Int) { if states.indices.contains(index) { states[index].toggle() } }
}

// MARK: - Tab bar

private struct TabBarPreview: View {
    let spec: ComponentSpec
    @State private var selection = 0
    private var accent: Color { Color(spec.accent) }

    var body: some View {
        HStack {
            ForEach(Array(spec.items.enumerated()), id: \.offset) { index, item in
                Button { selection = index } label: {
                    VStack(spacing: 4) {
                        Image(systemName: item.systemImage ?? "circle")
                            .font(.system(size: 18))
                        Text(item.title)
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

// MARK: - Navigation list

private struct NavigationListPreview: View {
    let spec: ComponentSpec

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(spec.label)
                .font(.subheadline.weight(.semibold))
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
            Divider()
            ForEach(Array(spec.items.enumerated()), id: \.offset) { index, item in
                HStack {
                    Label(item.title, systemImage: item.systemImage ?? "circle")
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 11)
                if index != spec.items.count - 1 { Divider() }
            }
        }
        .frame(maxWidth: 320)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color.primary.opacity(0.06))
        )
    }
}

// MARK: - Card

private struct CardPreview: View {
    let spec: ComponentSpec
    private var colors: [Color] {
        let base = spec.colors.count >= 2
            ? Array(spec.colors.prefix(2))
            : [spec.accent, ComponentGenerator.companion(for: spec.accent)]
        return base.map(Color.init)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(height: 90)
            Text(spec.label).font(.headline)
            Text(spec.items.first?.title ?? "")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(16)
        .frame(maxWidth: 300, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color.primary.opacity(0.06))
        )
    }
}

// MARK: - Text field

private struct TextFieldPreview: View {
    let spec: ComponentSpec
    @State private var text = ""
    private var accent: Color { Color(spec.accent) }

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)
            TextField(spec.label, text: $text)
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

// MARK: - Segmented

private struct SegmentedPreview: View {
    let spec: ComponentSpec
    @State private var selection = 0

    var body: some View {
        Picker("", selection: $selection) {
            ForEach(Array(spec.items.enumerated()), id: \.offset) { index, item in
                Text(item.title).tag(index)
            }
        }
        .pickerStyle(.segmented)
        .labelsHidden()
        .frame(maxWidth: 280)
    }
}

// MARK: - Slider

private struct SliderPreview: View {
    let spec: ComponentSpec
    @State private var value = 0.5
    private var accent: Color { Color(spec.accent) }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(spec.label).font(.subheadline)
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

// MARK: - Progress

private struct ProgressPreview: View {
    let spec: ComponentSpec
    @State private var progress = 0.65
    private var accent: Color { Color(spec.accent) }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(spec.label).font(.subheadline)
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
