//
//  AnalyzeCodeScreen.swift
//  CoreLocalAIKit
//
//  Analyze Code — paste Swift, get a summary, category, complexity, auto tags and
//  ranked improvement suggestions. Split layout: highlighted source on the left,
//  the on-device analysis on the right. Wired to the shared AssistantViewModel
//  (LocalAIEngine → LocalAIResult).
//

import SwiftUI

struct AnalyzeCodeScreen: View {
    @EnvironmentObject private var viewModel: AssistantViewModel
    @EnvironmentObject private var settings: AppSettings

    @State private var isEditing = false

    var body: some View {
        HStack(spacing: 0) {
            codePane
                .frame(maxWidth: .infinity)
            Divider()
            resultPane
                .frame(maxWidth: .infinity)
        }
        .background(Surface.chrome)
        .task {
            // Seed the design's sample so the screen reads as populated, then run.
            if viewModel.result == nil && viewModel.inputText.isEmpty {
                viewModel.inputText = Self.sampleCode
                viewModel.runAnalysis()
            }
        }
    }

    // MARK: Left — code

    private var codePane: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Text("Pasted Swift").font(.system(size: 12.5, weight: .semibold))
                Text("\(lineCount) lines · UserService.swift")
                    .font(.system(size: 11.5)).foregroundStyle(.tertiary)
                Spacer()
                Button(isEditing ? "Done" : "Edit") { isEditing.toggle() }
                    .buttonStyle(.plain)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Color.accentColor)
            }
            .padding(.horizontal, 18)
            .frame(height: 42)
            Divider()

            Group {
                if isEditing {
                    TextEditor(text: $viewModel.inputText)
                        .font(.system(size: 12.5, design: .monospaced))
                        .scrollContentBackground(.hidden)
                        .padding(10)
                } else {
                    ScrollView {
                        Text(SwiftSyntax.highlight(viewModel.inputText))
                            .lineSpacing(3)
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.vertical, 14)
                            .padding(.horizontal, 16)
                    }
                }
            }
            .frame(maxHeight: .infinity)

            Divider()
            HStack(spacing: 10) {
                Button {
                    viewModel.runAnalysis()
                } label: {
                    Label("Re-analyze", systemImage: "wand.and.stars")
                        .font(.system(size: 13, weight: .medium))
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .keyboardShortcut(.return, modifiers: .command)
                .disabled(!viewModel.canRun)

                Spacer()
                if viewModel.isRunning {
                    HStack(spacing: 6) {
                        ProgressView().controlSize(.small)
                        Text("Analyzing…").font(.system(size: 11.5)).foregroundStyle(.secondary)
                    }
                } else {
                    OnDeviceMeta(detail: "Analyzed on-device", leading: settings.modelMode.title)
                }
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
        }
    }

    // MARK: Right — analysis

    private var resultPane: some View {
        ScrollView {
            if let result = viewModel.result {
                VStack(alignment: .leading, spacing: 20) {
                    block {
                        SectionLabel(text: "Summary", systemImage: "sparkles")
                        Text(LocalizedStringKey(result.summary))
                            .font(.system(size: 13.5)).lineSpacing(2)
                            .foregroundStyle(.primary)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    HStack(alignment: .top, spacing: 20) {
                        block {
                            SectionLabel(text: "Category")
                            Chip(text: result.category, accent: true, height: 26, fontSize: 12.5)
                        }
                        block {
                            SectionLabel(text: "Complexity")
                            complexity
                        }
                    }

                    if !result.tags.isEmpty {
                        block {
                            SectionLabel(text: "Auto tags")
                            FlowLayout(spacing: 6) {
                                ForEach(result.tags, id: \.self) { Chip(text: $0) }
                            }
                        }
                    }

                    if settings.showDeveloperSuggestions && !result.suggestions.isEmpty {
                        block {
                            SectionLabel(text: "Suggestions", trailing: "\(result.suggestions.count)")
                            VStack(spacing: 8) {
                                ForEach(Array(result.suggestions.enumerated()), id: \.offset) { index, text in
                                    IssueRow(severity: Self.severity(for: text, index: index), text: text)
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, 22)
                .padding(.vertical, 18)
                .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                emptyOrError
            }
        }
    }

    private var complexity: some View {
        let value = Self.complexityFraction(for: viewModel.inputText)
        return HStack(spacing: 9) {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.primary.opacity(0.08))
                    Capsule()
                        .fill(LinearGradient(colors: [Color.accentColor, Color(hex: "#8F8DFF")],
                                             startPoint: .leading, endPoint: .trailing))
                        .frame(width: geo.size.width * value)
                }
            }
            .frame(width: 90, height: 6)
            Text(Self.complexityLabel(value)).font(.system(size: 12)).foregroundStyle(.tertiary)
        }
    }

    @ViewBuilder private var emptyOrError: some View {
        VStack(spacing: 8) {
            if let message = viewModel.errorMessage {
                Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(Theme.orange).font(.system(size: 24))
                Text(message).font(.system(size: 13)).foregroundStyle(.secondary).multilineTextAlignment(.center)
            } else if viewModel.isRunning {
                ProgressView()
            } else {
                Image(systemName: "chevron.left.forwardslash.chevron.right")
                    .font(.system(size: 26)).foregroundStyle(.tertiary)
                Text("Paste Swift on the left and analyze").font(.system(size: 13)).foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 320)
        .padding(40)
    }

    @ViewBuilder private func block<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 9) { content() }
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: Derived

    private var lineCount: Int {
        viewModel.inputText.split(separator: "\n", omittingEmptySubsequences: false).count
    }

    static func complexityFraction(for code: String) -> Double {
        let lines = max(1, code.split(separator: "\n").count)
        let bangs = code.filter { $0 == "!" }.count
        let nesting = code.filter { $0 == "{" }.count
        let raw = 0.15 + Double(lines) / 36 + Double(bangs) * 0.06 + Double(nesting) * 0.04
        return min(1, max(0.08, raw))
    }

    static func complexityLabel(_ value: Double) -> String {
        switch value {
        case ..<0.34: return "Low"
        case ..<0.7:  return "Moderate"
        default:      return "High"
        }
    }

    static func severity(for text: String, index: Int) -> Theme.Severity {
        let lower = text.lowercased()
        if lower.contains("force") || lower.contains("crash") || lower.contains("avoid") || lower.contains("race") {
            return .high
        }
        if lower.contains("async") || lower.contains("consider") || lower.contains("instead") || lower.contains("@mainactor") {
            return .medium
        }
        return index == 0 ? .high : .low
    }

    private static let sampleCode = """
    func loadProfile(id: String) {
        let url = URL(string: "https://api.app.com/u/\\(id)")!
        URLSession.shared.dataTask(with: url) { data, _, _ in
            let user = try! JSONDecoder()
                .decode(User.self, from: data!)
            DispatchQueue.main.async {
                self.user = user
            }
        }.resume()
    }
    """
}

// MARK: - Issue row

/// A single ranked suggestion (`.issue`) with a severity glyph disc.
struct IssueRow: View {
    let severity: Theme.Severity
    let text: String

    @State private var hovering = false

    private var title: String {
        text.split(separator: ".").first.map { String($0) + "." } ?? text
    }
    private var body_: String? {
        let parts = text.split(separator: ".", maxSplits: 1).map(String.init)
        guard parts.count > 1 else { return nil }
        let rest = parts[1].trimmingCharacters(in: .whitespaces)
        return rest.isEmpty ? nil : rest
    }

    var body: some View {
        HStack(alignment: .top, spacing: 11) {
            Image(systemName: severity.systemImage)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(severity.color)
                .frame(width: 24, height: 24)
                .background(severity.color.opacity(0.15), in: RoundedRectangle(cornerRadius: Theme.Radius.sm, style: .continuous))
            VStack(alignment: .leading, spacing: 3) {
                Text(LocalizedStringKey(title))
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)
                if let body_ {
                    Text(LocalizedStringKey(body_))
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right").font(.system(size: 12, weight: .semibold)).foregroundStyle(.tertiary)
        }
        .padding(12)
        .background(hovering ? Surface.hover : Surface.card,
                    in: RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous).stroke(Surface.separator, lineWidth: 0.5))
        .onHover { hovering = $0 }
    }
}
