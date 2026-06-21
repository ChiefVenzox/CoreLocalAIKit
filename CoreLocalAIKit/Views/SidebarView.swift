//
//  SidebarView.swift
//  CoreLocalAIKit
//
//  The left panel, styled after the macOS design handoff: a gradient brand mark
//  with an "ON-DEVICE INTELLIGENCE" subtitle, the Workspace / App nav groups with
//  accent-filled selection, and a pinned on-device model-status card at the foot.
//  It lives inside the real NavigationSplitView sidebar column (native chrome),
//  but the nav content is custom-drawn to match the design exactly.
//

import SwiftUI

struct SidebarView: View {
    @Binding var selection: AppSection
    @EnvironmentObject private var history: HistoryStore
    @EnvironmentObject private var settings: AppSettings

    private var capability: ModelCapability { settings.modelMode.capability }

    private var libraryCount: Int {
        TagLibrary.items(from: history.items).count
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            brand

            ScrollView {
                VStack(alignment: .leading, spacing: 1) {
                    groupLabel("Workspace")
                    navItem(.chat)
                    navItem(.ask)
                    navItem(.analyzeCode)
                    navItem(.summarize)
                    navItem(.tags, badge: libraryCount)

                    groupLabel("App")
                    navItem(.settings)
                }
                .padding(.horizontal, 10)
                .padding(.bottom, 8)
            }

            modelStatusCard
        }
        .frame(minWidth: 224)
        .background(Surface.chrome)
    }

    // MARK: Brand

    private var brand: some View {
        HStack(spacing: 9) {
            BrandMark(size: 28)
            VStack(alignment: .leading, spacing: 1) {
                Text("CoreLocalAIKit")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.primary)
                Text("ON-DEVICE INTELLIGENCE")
                    .font(.system(size: 10.5, weight: .medium))
                    .tracking(0.2)
                    .foregroundStyle(.tertiary)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16)
        .padding(.top, 4)
        .padding(.bottom, 12)
    }

    // MARK: Nav

    private func groupLabel(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(.tertiary)
            .padding(.horizontal, 10)
            .padding(.top, 12)
            .padding(.bottom, 5)
    }

    private func navItem(_ section: AppSection, badge: Int = 0) -> some View {
        let isActive = selection == section
        return Button {
            selection = section
        } label: {
            HStack(spacing: 10) {
                Image(systemName: section.systemImage)
                    .font(.system(size: 14, weight: .medium))
                    .frame(width: 18, height: 18)
                    .foregroundStyle(isActive ? AnyShapeStyle(.white) : AnyShapeStyle(.secondary))
                Text(section.title)
                    .font(.system(size: 13.5, weight: .medium))
                    .foregroundStyle(isActive ? AnyShapeStyle(.white) : AnyShapeStyle(.primary))
                Spacer(minLength: 0)
                if badge > 0 {
                    Text("\(badge)")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(isActive ? AnyShapeStyle(.white) : AnyShapeStyle(.secondary))
                        .padding(.horizontal, 7)
                        .padding(.vertical, 1)
                        .background(
                            isActive ? AnyShapeStyle(Color.white.opacity(0.25))
                                     : AnyShapeStyle(Color.primary.opacity(0.08)),
                            in: Capsule()
                        )
                }
            }
            .padding(.horizontal, 10)
            .frame(height: 32)
            .background {
                if isActive {
                    RoundedRectangle(cornerRadius: Theme.Radius.sm, style: .continuous)
                        .fill(Color.accentColor)
                        .shadow(color: Theme.accentPress.opacity(0.35), radius: 2, y: 1)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(NavItemButtonStyle(isActive: isActive))
    }

    // MARK: Model status footer

    private var modelStatusCard: some View {
        Button {
            selection = .settings
        } label: {
            HStack(spacing: 9) {
                Circle()
                    .fill(Theme.statusColor(for: capability.status))
                    .frame(width: 8, height: 8)
                    .overlay(
                        Circle()
                            .stroke(Theme.statusColor(for: capability.status).opacity(0.20), lineWidth: 3)
                    )
                VStack(alignment: .leading, spacing: 1) {
                    Text(capability.title)
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                    HStack(spacing: 5) {
                        LocalPill()
                        Text("· \(capability.status.label)")
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(9)
            .background(Surface.card2, in: RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                    .stroke(Surface.separator, lineWidth: 0.5)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(10)
    }
}

/// Hover tint for inactive nav rows (active rows keep their accent fill).
private struct NavItemButtonStyle: ButtonStyle {
    let isActive: Bool
    @State private var hovering = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background {
                if !isActive && hovering {
                    RoundedRectangle(cornerRadius: Theme.Radius.sm, style: .continuous)
                        .fill(Surface.hover)
                }
            }
            .onHover { hovering = $0 }
            .animation(.easeOut(duration: 0.12), value: hovering)
    }
}
