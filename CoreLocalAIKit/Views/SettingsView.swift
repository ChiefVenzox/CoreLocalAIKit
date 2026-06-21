//
//  SettingsView.swift
//  CoreLocalAIKit
//
//  Settings shown both in the sidebar destination and in the standard macOS
//  Settings (⌘,) window. Bound directly to the shared `AppSettings`.
//

import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var history: HistoryStore

    private var activeCapability: ModelCapability { settings.modelMode.capability }
    private let capabilityModes: [ModelMode] = [.coreAI, .coreML, .mock]

    var body: some View {
        Form {
            Section {
                privacyBanner
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
            }

            Section("Model") {
                Picker("Model mode", selection: $settings.modelMode) {
                    ForEach(ModelMode.allCases) { mode in
                        Text(mode.title).tag(mode)
                    }
                }
                .pickerStyle(.segmented)

                Text(settings.modelMode.subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)

                CapabilityRow(capability: activeCapability, isSelected: true)
            }

            Section("Privacy") {
                LabeledContent("Privacy mode") {
                    Label("Local only", systemImage: "lock.fill")
                        .foregroundStyle(.green)
                }
                Text("No cloud APIs. Nothing leaves this device.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("Behavior") {
                Toggle("Save local history", isOn: $settings.saveHistory)
                Toggle("Show developer suggestions", isOn: $settings.showDeveloperSuggestions)
            }

            Section("History") {
                LabeledContent("Saved analyses", value: "\(history.items.count)")
                Button("Clear History", role: .destructive) {
                    history.clear()
                }
                .disabled(history.items.isEmpty)
            }

            Section("System Integration") {
                ForEach(capabilityModes) { mode in
                    CapabilityRow(capability: mode.capability,
                                  isSelected: settings.modelMode == mode)
                }
            }
        }
        .formStyle(.grouped)
        .frame(minWidth: 360, idealWidth: 420)
        .navigationTitle("Settings")
    }

    /// Prominent "Local only" banner from the design handoff — reinforces the
    /// privacy-first, on-device promise at the top of Settings.
    private var privacyBanner: some View {
        HStack(spacing: 12) {
            Image(systemName: "lock.shield.fill")
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(Theme.green)
                .frame(width: 38, height: 38)
                .background(Theme.green.opacity(0.14), in: RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text("Local only — your data never leaves this Mac")
                    .font(.callout.weight(.semibold))
                Text("Documents, code, and prompts are processed entirely on-device. No network requests, no cloud, no telemetry.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.green.opacity(0.08),
                    in: RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                .stroke(Theme.green.opacity(0.22), lineWidth: 0.5)
        )
    }
}
