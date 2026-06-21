//
//  Theme.swift
//  CoreLocalAIKit
//
//  Central design tokens + a few small, reusable building blocks, translated
//  from the macOS design handoff. The goal is to give
//  every view one shared vocabulary — accent, radii, status colors, the brand
//  mark, and the on-device "model status" pill — so the app reads as one
//  coherent, macOS-native surface.
//
//  Colors here intentionally mirror the handoff's CSS custom properties:
//    --accent #5E5CE6 · --green #30D158 · --orange #FF9F0A · --red #FF453A
//    --radius-lg 14 · --radius-md 10 · --radius-sm 7
//

import SwiftUI

enum Theme {

    // MARK: Accent + status

    /// System indigo (#5E5CE6). Also set as the asset-catalog AccentColor so
    /// `Color.accentColor` and control tints match without per-view overrides.
    static let accent = Color(red: 0.369, green: 0.361, blue: 0.902)
    static let accentPress = Color(red: 0.294, green: 0.286, blue: 0.784) // #4B49C8

    static let green = Color(red: 0.188, green: 0.820, blue: 0.345)  // #30D158
    static let orange = Color(red: 1.000, green: 0.624, blue: 0.039)  // #FF9F0A
    static let red = Color(red: 1.000, green: 0.271, blue: 0.227)     // #FF453A

    /// Brand gradient used by the sidebar mark (and anywhere an accent fill fits).
    static let brandGradient = LinearGradient(
        colors: [Color(red: 0.478, green: 0.471, blue: 1.0), accent, accentPress],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    // MARK: Radii

    enum Radius {
        static let lg: CGFloat = 14
        static let md: CGFloat = 10
        static let sm: CGFloat = 7
    }

    static func statusColor(for status: ModelCapability.Status) -> Color {
        switch status {
        case .ready: return green
        case .attention: return orange
        case .unavailable: return red
        }
    }

    // MARK: Suggestion severity (Analyze Code "issue" rows)

    enum Severity {
        case high, medium, low

        var color: Color {
            switch self {
            case .high:   return Theme.red
            case .medium: return Theme.orange
            case .low:    return Theme.green
            }
        }

        var systemImage: String {
            switch self {
            case .high:   return "exclamationmark.triangle.fill"
            case .medium: return "bolt.fill"
            case .low:    return "checkmark"
            }
        }
    }
}

// MARK: - Brand mark

/// The rounded, gradient app mark with a sparkles glyph — the sidebar identity.
struct BrandMark: View {
    var size: CGFloat = 28

    var body: some View {
        RoundedRectangle(cornerRadius: size * 0.29, style: .continuous)
            .fill(Theme.brandGradient)
            .frame(width: size, height: size)
            .overlay(
                Image(systemName: "sparkles")
                    .font(.system(size: size * 0.55, weight: .semibold))
                    .foregroundStyle(.white)
            )
            .overlay(
                RoundedRectangle(cornerRadius: size * 0.29, style: .continuous)
                    .stroke(.white.opacity(0.35), lineWidth: 0.5)
                    .blendMode(.overlay)
            )
            .shadow(color: Theme.accentPress.opacity(0.4), radius: 3, y: 2)
    }
}

// MARK: - Local / on-device pill

/// The small green "Local" lock pill used throughout the handoff to reinforce
/// the on-device, privacy-first promise.
struct LocalPill: View {
    var text: String = "Local"

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: "lock.fill")
                .font(.system(size: 9, weight: .semibold))
            Text(text)
                .font(.system(size: 10, weight: .semibold))
        }
        .foregroundStyle(Theme.green)
    }
}

// MARK: - Callout

/// A soft, accent-tinted callout box (the handoff's `.callout` / TL;DR accent).
struct Callout<Content: View>: View {
    var systemImage: String = "bolt.fill"
    @ViewBuilder var content: () -> Content

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Image(systemName: systemImage)
                .foregroundStyle(Theme.accent)
                .imageScale(.small)
            content()
                .font(.callout)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(11)
        .background(Theme.accent.opacity(0.10),
                    in: RoundedRectangle(cornerRadius: Theme.Radius.sm, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radius.sm, style: .continuous)
                .stroke(Theme.accent.opacity(0.18), lineWidth: 0.5)
        )
    }
}

// MARK: - Model capability UI

struct ModelStatusBadge: View {
    let capability: ModelCapability
    var showsTitle = false

    private var color: Color { Theme.statusColor(for: capability.status) }

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: capability.status.systemImage)
                .imageScale(.small)
            if showsTitle {
                Text(capability.title)
            }
            Text(capability.status.label)
        }
        .font(.caption2.weight(.semibold))
        .foregroundStyle(color)
        .padding(.horizontal, 7)
        .padding(.vertical, 4)
        .background(color.opacity(0.12), in: Capsule())
        .overlay(Capsule().stroke(color.opacity(0.24), lineWidth: 0.5))
        .help(capability.detail)
    }
}

struct CapabilityRow: View {
    let capability: ModelCapability
    var isSelected = false

    private var color: Color { Theme.statusColor(for: capability.status) }

    var body: some View {
        HStack(alignment: .top, spacing: 11) {
            Image(systemName: capability.systemImage)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(color)
                .frame(width: 30, height: 30)
                .background(color.opacity(0.12),
                            in: RoundedRectangle(cornerRadius: Theme.Radius.sm, style: .continuous))

            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .firstTextBaseline, spacing: 7) {
                    Text(capability.title)
                        .font(.callout.weight(.semibold))
                    Text(capability.badge)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(.background.tertiary, in: Capsule())
                    if capability.isNewSystem {
                        Text("New system")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(Theme.accent)
                    }
                    Spacer(minLength: 8)
                    ModelStatusBadge(capability: capability)
                }

                Text(capability.summary)
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Text(capability.detail)
                    .font(.caption)
                    .foregroundStyle(.tertiary)
                    .fixedSize(horizontal: false, vertical: true)

                if let setupHint = capability.setupHint, !capability.isReady {
                    Label(setupHint, systemImage: "wrench.and.screwdriver")
                        .font(.caption2)
                        .foregroundStyle(color)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                .fill(isSelected ? color.opacity(0.08) : Color.primary.opacity(0.035))
        )
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                .stroke(isSelected ? color.opacity(0.28) : Color.primary.opacity(0.08), lineWidth: 0.5)
        )
    }
}
