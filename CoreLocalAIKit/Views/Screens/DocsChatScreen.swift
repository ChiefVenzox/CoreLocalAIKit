//
//  DocsChatScreen.swift
//  CoreLocalAIKit
//
//  Docs Chat — sourced semantic search over Apple documentation. Each assistant
//  turn can cite the Apple docs it retrieved (as source cards), show a live UI
//  preview with copy-paste code, and a small on-device meta line. Wired to the
//  real ChatViewModel (DocRetriever + Foundation Models / offline grounding).
//

import SwiftUI

struct DocsChatScreen: View {
    @EnvironmentObject private var chat: ChatViewModel
    @EnvironmentObject private var settings: AppSettings

    var body: some View {
        VStack(spacing: 0) {
            thread
            Divider()
            composer
        }
        .background(Surface.chrome)
    }

    // MARK: Thread

    private var thread: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 22) {
                    ForEach(chat.messages) { message in
                        MessageRow(message: message, modelTitle: settings.modelMode.title)
                            .id(message.id)
                    }
                }
                .padding(.horizontal, 30)
                .padding(.vertical, 28)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .onChange(of: chat.messages.count) {
                if let last = chat.messages.last {
                    withAnimation(.easeOut(duration: 0.25)) { proxy.scrollTo(last.id, anchor: .bottom) }
                }
            }
        }
    }

    // MARK: Composer

    private var composer: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                Button { } label: {
                    Image(systemName: "plus").font(.system(size: 16, weight: .medium))
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .help("Attach")

                TextField("Ask about any Apple framework…", text: $chat.input, axis: .vertical)
                    .textFieldStyle(.plain)
                    .font(.system(size: 14))
                    .lineLimit(1...5)

                Button { chat.send() } label: {
                    if chat.isResponding {
                        ProgressView().controlSize(.small).frame(width: 32, height: 32)
                    } else {
                        Image(systemName: "arrow.up")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 32, height: 32)
                            .background(Color.accentColor, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                    }
                }
                .buttonStyle(.plain)
                .keyboardShortcut(.return, modifiers: [])
                .disabled(!chat.canSend)
            }
            .padding(7)
            .background(Surface.card2, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 13, style: .continuous).stroke(Surface.separator, lineWidth: 0.5))

            HStack {
                Label("Searches your indexed documentation locally", systemImage: "magnifyingglass")
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(Theme.green)
                Spacer()
                Text("⏎ to send").font(.system(size: 11.5)).foregroundStyle(.tertiary)
            }
        }
        .padding(.horizontal, 30)
        .padding(.top, 12)
        .padding(.bottom, 18)
    }
}

// MARK: - Message row

private struct MessageRow: View {
    let message: ChatMessage
    let modelTitle: String

    var body: some View {
        if message.role == .user {
            HStack {
                Spacer(minLength: 60)
                Text(LocalizedStringKey(message.text))
                    .font(.system(size: 14))
                    .lineSpacing(1)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(Color.accentColor, in: UnevenRoundedRectangle(
                        topLeadingRadius: 16, bottomLeadingRadius: 16,
                        bottomTrailingRadius: 4, topTrailingRadius: 16, style: .continuous))
                    .frame(maxWidth: 480, alignment: .trailing)
            }
        } else {
            HStack(alignment: .top, spacing: 12) {
                AIAvatar(size: 28)
                VStack(alignment: .leading, spacing: 13) {
                    if message.isLoading {
                        HStack(spacing: 6) {
                            ProgressView().controlSize(.small)
                            Text("Searching docs…").font(.system(size: 13)).foregroundStyle(.secondary)
                        }
                    } else {
                        Text(LocalizedStringKey(message.text))
                            .font(.system(size: 14))
                            .lineSpacing(3)
                            .foregroundStyle(.primary)
                            .textSelection(.enabled)
                            .fixedSize(horizontal: false, vertical: true)

                        if let code = message.code {
                            CodeBlockView(code: code, showsCopy: true)
                        }
                        if message.node != nil || message.spec != nil { preview }
                        if !message.sources.isEmpty { sourceGrid }
                        if !message.sources.isEmpty {
                            OnDeviceMeta(detail: "\(modelTitle) · \(AppleDocs.all.count) docs searched")
                        }
                    }
                }
                .frame(maxWidth: 760, alignment: .leading)
                Spacer(minLength: 0)
            }
        }
    }

    @ViewBuilder private var preview: some View {
        VStack(spacing: 8) {
            if let node = message.node {
                UINodeView(node: node)
            } else if let spec = message.spec {
                GeneratedComponentView(spec: spec)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 18)
        .background(Surface.code, in: RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
    }

    private var sourceGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
            ForEach(Array(message.sources.enumerated()), id: \.element.id) { index, doc in
                SourceCard(doc: doc, number: index + 1)
            }
        }
    }
}

// MARK: - Source card

private struct SourceCard: View {
    let doc: DocEntry
    let number: Int

    @State private var hovering = false

    var body: some View {
        Link(destination: URL(string: doc.url) ?? URL(string: "https://developer.apple.com")!) {
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 6) {
                    Image(systemName: "doc.text").font(.system(size: 11, weight: .semibold))
                    Text(doc.framework).font(.system(size: 11, weight: .semibold))
                }
                .foregroundStyle(.secondary)

                Text(doc.symbol)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                Text("\(doc.framework) · \(doc.members.first ?? "Symbol")")
                    .font(.system(size: 11))
                    .foregroundStyle(.tertiary)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 13)
            .padding(.vertical, 11)
            .background(hovering ? Surface.hover : Surface.card2,
                        in: RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
            .overlay(alignment: .topTrailing) {
                Text("\(number)")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(Color.accentColor)
                    .frame(width: 18, height: 18)
                    .background(Color.accentColor.opacity(0.14), in: RoundedRectangle(cornerRadius: 5, style: .continuous))
                    .padding(10)
            }
            .overlay(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous).stroke(Surface.separator, lineWidth: 0.5))
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .help(doc.url)
    }
}
