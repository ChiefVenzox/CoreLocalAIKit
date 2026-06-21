//
//  SettingsScreen.swift
//  CoreLocalAIKit
//
//  Settings — model selector, privacy promise, appearance, and the documentation
//  index. Matches the design while binding to the real AppSettings (model mode,
//  theme, accent, behavior) and the live on-device capability status. The native
//  macOS Settings (⌘,) window keeps using the system Form-style SettingsView.
//

import SwiftUI

struct SettingsScreen: View {
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var history: HistoryStore

    private let modes: [ModelMode] = [.coreAI, .coreML, .mock]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 26) {
                privacyBanner
                modelsSection
                appearanceSection
                behaviorSection
                indexSection
            }
            .frame(maxWidth: 760, alignment: .leading)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 30)
            .padding(.vertical, 26)
        }
        .background(Surface.chrome)
    }

    // MARK: Privacy banner

    private var privacyBanner: some View {
        HStack(spacing: 14) {
            Image(systemName: "lock.fill")
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 40, height: 40)
                .background(Color.accentColor, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                .shadow(color: Theme.accentPress.opacity(0.4), radius: 6, y: 3)
            VStack(alignment: .leading, spacing: 3) {
                Text("Local only — your data never leaves this Mac")
                    .font(.system(size: 14, weight: .semibold))
                Text("Documents, code, and prompts are processed entirely on-device. No network requests, no cloud, no telemetry.")
                    .font(.system(size: 12.5)).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 8)
            HStack(spacing: 6) {
                Circle().fill(Theme.green).frame(width: 7, height: 7)
                Text("Verified offline").font(.system(size: 11.5, weight: .semibold))
            }
            .foregroundStyle(Theme.green)
            .padding(.horizontal, 11).padding(.vertical, 5)
            .background(Theme.green.opacity(0.14), in: Capsule())
        }
        .padding(16)
        .background(
            LinearGradient(colors: [Color.accentColor.opacity(0.14), .clear], startPoint: .leading, endPoint: .trailing),
            in: RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
        )
        .overlay(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous).stroke(Color.accentColor.opacity(0.22), lineWidth: 0.5))
    }

    // MARK: Models

    private var modelsSection: some View {
        section(title: "Models", systemImage: "cpu") {
            VStack(spacing: 0) {
                ForEach(Array(modes.enumerated()), id: \.element) { index, mode in
                    if index > 0 { Divider() }
                    modelRow(mode)
                }
            }
        } footer: {
            Label("Apple Intelligence requires Apple silicon · on-device system model",
                  systemImage: "bolt.fill")
                .font(.system(size: 11.5)).foregroundStyle(.tertiary)
        }
    }

    private func modelRow(_ mode: ModelMode) -> some View {
        let capability = mode.capability
        let isActive = settings.modelMode == mode
        return Button {
            settings.modelMode = mode
        } label: {
            HStack(spacing: 13) {
                ZStack {
                    Circle()
                        .stroke(isActive ? Color.accentColor : Color.secondary.opacity(0.5), lineWidth: 1.5)
                        .frame(width: 19, height: 19)
                    if isActive {
                        Circle().fill(Color.accentColor).frame(width: 19, height: 19)
                        Image(systemName: "checkmark").font(.system(size: 10, weight: .bold)).foregroundStyle(.white)
                    }
                }
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 8) {
                        Text(capability.title).font(.system(size: 13.5, weight: .semibold))
                        if isActive {
                            Chip(text: "Active", accent: true, height: 19, fontSize: 10.5)
                        }
                    }
                    Text(mode.subtitle).font(.system(size: 11.5)).foregroundStyle(.tertiary)
                }
                Spacer()
                statusTrailing(capability)
            }
            .padding(.horizontal, 16).padding(.vertical, 13)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder private func statusTrailing(_ capability: ModelCapability) -> some View {
        if capability.isReady {
            HStack(spacing: 6) {
                Circle().fill(Theme.green).frame(width: 6, height: 6)
                Text(capability.badge).font(.system(size: 12)).foregroundStyle(.secondary)
            }
        } else {
            HStack(spacing: 5) {
                Image(systemName: capability.status.systemImage).font(.system(size: 11))
                Text(capability.status.label).font(.system(size: 12, weight: .medium))
            }
            .foregroundStyle(Theme.statusColor(for: capability.status))
        }
    }

    // MARK: Appearance

    private var appearanceSection: some View {
        section(title: "Appearance", systemImage: "sparkles") {
            VStack(spacing: 0) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Theme").font(.system(size: 13.5, weight: .semibold))
                        Text("Match the system or pick a fixed appearance")
                            .font(.system(size: 11.5)).foregroundStyle(.tertiary)
                    }
                    Spacer()
                    SegmentedControl(options: Appearance.allCases,
                                     selection: $settings.appearance,
                                     label: { $0.label },
                                     systemImage: { $0.systemImage })
                }
                .padding(.horizontal, 16).padding(.vertical, 13)

                Divider()

                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Accent color").font(.system(size: 13.5, weight: .semibold))
                        Text("Used across selection and highlights")
                            .font(.system(size: 11.5)).foregroundStyle(.tertiary)
                    }
                    Spacer()
                    HStack(spacing: 9) {
                        ForEach(AccentChoice.allCases) { choice in
                            swatch(choice)
                        }
                    }
                }
                .padding(.horizontal, 16).padding(.vertical, 13)
            }
        }
    }

    private func swatch(_ choice: AccentChoice) -> some View {
        let isOn = settings.accent == choice
        return Button {
            settings.accent = choice
        } label: {
            Circle()
                .fill(choice.color)
                .frame(width: 24, height: 24)
                .overlay {
                    if isOn { Image(systemName: "checkmark").font(.system(size: 11, weight: .bold)).foregroundStyle(.white) }
                }
                .overlay(Circle().stroke(.black.opacity(0.15), lineWidth: 0.5))
                // Two-ring selection (.swatch.on): an inset chrome gap, then the colour ring.
                .overlay {
                    if isOn {
                        Circle().stroke(Surface.chrome, lineWidth: 2).padding(-2)
                            .overlay(Circle().stroke(choice.color, lineWidth: 2).padding(-4))
                    }
                }
        }
        .buttonStyle(.plain)
        .help(choice.label)
    }

    // MARK: Behavior

    private var behaviorSection: some View {
        section(title: "Behavior", systemImage: "slider.horizontal.3") {
            VStack(spacing: 0) {
                toggleLine("Save local history", "Persist analyses to this Mac so they appear in Tags and the sidebar.",
                           isOn: $settings.saveHistory)
                Divider()
                toggleLine("Show developer suggestions", "Surface the ranked improvement hints on the Analyze screen.",
                           isOn: $settings.showDeveloperSuggestions)
            }
        } footer: {
            HStack {
                Text("\(history.items.count) saved \(history.items.count == 1 ? "analysis" : "analyses")")
                    .font(.system(size: 11.5)).foregroundStyle(.tertiary)
                Spacer()
                Button("Clear History", role: .destructive) { history.clear() }
                    .controlSize(.small)
                    .disabled(history.items.isEmpty)
            }
        }
    }

    // MARK: Documentation index

    private var indexSection: some View {
        section(title: "Documentation index", systemImage: "doc.text") {
            VStack(spacing: 0) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Indexed documentation").font(.system(size: 13.5, weight: .semibold))
                        Text("\(AppleDocs.all.count) symbols · SwiftUI, Foundation, FoundationModels")
                            .font(.system(size: 11.5)).foregroundStyle(.tertiary)
                    }
                    Spacer()
                    Button("Manage") {}
                        .controlSize(.small)
                }
                .padding(.horizontal, 16).padding(.vertical, 13)

                Divider()

                toggleLine("Re-index on launch", "Keep embeddings fresh as docsets update.",
                           isOn: $settings.reindexOnLaunch)
            }
        }
    }

    // MARK: Building blocks

    private func toggleLine(_ title: String, _ subtitle: String, isOn: Binding<Bool>) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 13.5, weight: .semibold))
                Text(subtitle).font(.system(size: 11.5)).foregroundStyle(.tertiary)
            }
            Spacer()
            Toggle("", isOn: isOn).toggleStyle(.switch).labelsHidden().tint(Theme.green)
        }
        .padding(.horizontal, 16).padding(.vertical, 13)
    }

    @ViewBuilder
    private func section<Content: View, Footer: View>(
        title: String,
        systemImage: String,
        @ViewBuilder content: () -> Content,
        @ViewBuilder footer: () -> Footer = { EmptyView() }
    ) -> some View {
        VStack(alignment: .leading, spacing: 11) {
            SectionLabel(text: title, systemImage: systemImage, size: 13)
            content()
                .background(Surface.card, in: RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous).stroke(Surface.separator, lineWidth: 0.5))
            footer()
        }
    }
}
