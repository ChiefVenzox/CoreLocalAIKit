//
//  DesignKit.swift
//  CoreLocalAIKit
//
//  Shared building blocks translated from the design handoff. The handoff is
//  HTML/CSS with hand-tuned light/dark custom properties; here we map those to
//  *native* semantic colors so the window adapts to light/dark for free, and pull
//  the accent from the environment (`.tint`) so the user's chosen swatch flows
//  through every chip, citation, and selection.
//
//  Token mapping (handoff CSS → native):
//    --accent            → Color.accentColor (driven by .tint)
//    --accent-soft       → accentColor.opacity(0.14)
//    --card / --card-2   → .background.secondary / Color.primary.opacity(0.04)
//    --sep               → Color(nsColor: .separatorColor)
//    --hover             → Color.primary.opacity(0.06)
//    --text-1/2/3        → .primary / .secondary / .tertiary
//

import SwiftUI

// MARK: - Color helpers

public extension Color {
    /// Build a color from a `#RRGGBB` (or `#RGB`) hex string. Falls back to clear
    /// for malformed input so a typo never crashes a view.
    init(hex: String) {
        let raw = hex.trimmingCharacters(in: CharacterSet(charactersIn: "#")).lowercased()
        let expanded = raw.count == 3 ? raw.map { "\($0)\($0)" }.joined() : raw
        guard expanded.count == 6, let value = UInt64(expanded, radix: 16) else {
            self = .clear; return
        }
        self = Color(
            red: Double((value >> 16) & 0xFF) / 255,
            green: Double((value >> 8) & 0xFF) / 255,
            blue: Double(value & 0xFF) / 255
        )
    }

    /// A theme-reactive color that resolves to `light` in light mode and `dark`
    /// in dark mode — the native equivalent of the handoff's paired CSS tokens.
    static func dynamic(light: Color, dark: Color) -> Color {
        Color(nsColor: NSColor(name: nil) { appearance in
            let isDark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            return NSColor(isDark ? dark : light)
        })
    }
}

// MARK: - Surfaces

/// Centralized native surfaces so cards/separators read identically everywhere.
enum Surface {
    /// `--card`: the raised card fill.
    static let card = Color(nsColor: .controlBackgroundColor)
    /// `--card-2`: a slightly inset fill used for code wells and pills.
    static let card2 = Color.primary.opacity(0.045)
    /// `--sep`: hairline separators.
    static let separator = Color(nsColor: .separatorColor)
    /// `--hover`: subtle hover tint.
    static let hover = Color.primary.opacity(0.06)
    /// `--code-bg`: monospaced code well background.
    static let code = Color(nsColor: .textBackgroundColor)
    /// The chrome material used by the sidebar and toolbar.
    static let chrome = Color(nsColor: .windowBackgroundColor)
}

// MARK: - Chips

/// The handoff `.chip` pill — neutral by default, accent-tinted when `accent`.
struct Chip: View {
    let text: String
    var systemImage: String? = nil
    var accent: Bool = false
    var height: CGFloat = 24
    var fontSize: CGFloat = 11.5

    var body: some View {
        HStack(spacing: 5) {
            if let systemImage {
                Image(systemName: systemImage).font(.system(size: fontSize - 0.5, weight: .semibold))
            }
            Text(text).font(.system(size: fontSize, weight: .medium))
        }
        .padding(.horizontal, 9)
        .frame(height: height)
        .foregroundStyle(accent ? AnyShapeStyle(Color.accentColor) : AnyShapeStyle(Color.primary))
        .background(
            accent ? AnyShapeStyle(Color.accentColor.opacity(0.14))
                   : AnyShapeStyle(Color.primary.opacity(0.07)),
            in: Capsule()
        )
    }
}

/// The `.ar-label` / `.set-section-title` small section heading with an accent
/// glyph used above result blocks.
struct SectionLabel: View {
    let text: String
    var systemImage: String? = nil
    var trailing: String? = nil
    /// 12 for result `.ar-label`s, 13 for Settings `.set-section-title`s.
    var size: CGFloat = 12

    var body: some View {
        HStack(spacing: 6) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.system(size: size, weight: .semibold))
                    .foregroundStyle(Color.accentColor)
            }
            Text(text)
                .font(.system(size: size, weight: .semibold))
                .foregroundStyle(size >= 13 ? AnyShapeStyle(.primary) : AnyShapeStyle(.secondary))
            if let trailing {
                Text(trailing)
                    .font(.system(size: 10.5, weight: .bold))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 1)
                    .background(Surface.card2, in: Capsule())
            }
        }
    }
}

// MARK: - AI avatar

/// The gradient sparkle avatar used by chat / answer headers (`.ai-avatar`).
struct AIAvatar: View {
    var size: CGFloat = 28

    var body: some View {
        RoundedRectangle(cornerRadius: size * 0.32, style: .continuous)
            .fill(Theme.brandGradient)
            .frame(width: size, height: size)
            .overlay(
                Image(systemName: "sparkles")
                    .font(.system(size: size * 0.52, weight: .semibold))
                    .foregroundStyle(.white)
            )
            .shadow(color: Theme.accentPress.opacity(0.35), radius: 4, y: 2)
    }
}

// MARK: - Suggestion / follow-up chip (button)

/// The `.suggest-chip` follow-up button used on the Ask screen.
struct SuggestionChip: View {
    let text: String
    var action: () -> Void

    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            Text(text)
                .font(.system(size: 12.5, weight: .medium))
                .foregroundStyle(.primary)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(hovering ? Surface.hover : Surface.card2, in: Capsule())
                .overlay(Capsule().stroke(Surface.separator, lineWidth: 0.5))
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
    }
}

// MARK: - Segmented control (Brief / Standard / Detailed, theme picker, …)

/// The handoff `.seg` segmented control — a pill track with a sliding active
/// segment. Generic over any `Hashable` value so it serves several screens.
struct SegmentedControl<Value: Hashable>: View {
    let options: [Value]
    @Binding var selection: Value
    var label: (Value) -> String
    var systemImage: (Value) -> String? = { _ in nil }

    var body: some View {
        HStack(spacing: 2) {
            ForEach(options, id: \.self) { option in
                let isActive = option == selection
                Button {
                    selection = option
                } label: {
                    HStack(spacing: 5) {
                        if let image = systemImage(option) {
                            Image(systemName: image).font(.system(size: 11, weight: .semibold))
                        }
                        Text(label(option)).font(.system(size: 12.5, weight: .medium))
                    }
                    .foregroundStyle(isActive ? AnyShapeStyle(.primary) : AnyShapeStyle(.secondary))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 5)
                    .background {
                        if isActive {
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .fill(Surface.card)
                                .shadow(color: .black.opacity(0.12), radius: 1, y: 0.5)
                        }
                    }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(2)
        .background(Color.primary.opacity(0.07), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

// MARK: - On-device meta line

/// The small "On-device · Apple Intelligence · 312 docs · 0.9s" meta line.
struct OnDeviceMeta: View {
    let detail: String
    var leading: String = "On-device"

    var body: some View {
        HStack(spacing: 5) {
            Circle().fill(Theme.green).frame(width: 6, height: 6)
            Text(leading)
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(Theme.green)
            Text("· \(detail)")
                .font(.system(size: 11.5))
                .foregroundStyle(.tertiary)
        }
    }
}
