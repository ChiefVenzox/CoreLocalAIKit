//
//  AskScreen.swift
//  CoreLocalAIKit
//
//  Ask — quick one-shot Q&A answered entirely on-device. A centered question,
//  a doc-grounded answer card with an accent callout, related follow-up chips,
//  and a composer. Wired to AskViewModel (DocRetriever + Foundation Models).
//

import SwiftUI

struct AskScreen: View {
    @EnvironmentObject private var ask: AskViewModel

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    question
                    if let answer = ask.answer {
                        answerCard(answer)
                            .padding(.top, 16)
                    }
                    followUps
                        .padding(.top, 22)
                }
                .frame(maxWidth: 760, alignment: .leading)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 30)
                .padding(.vertical, 26)
            }
            Divider()
            composer
        }
        .background(Surface.chrome)
    }

    // MARK: Question

    private var question: some View {
        Text(LocalizedStringKey(ask.askedQuestion))
            .font(.system(size: 21, weight: .semibold))
            .foregroundStyle(.primary)
            .lineSpacing(3)
            .fixedSize(horizontal: false, vertical: true)
    }

    // MARK: Answer

    private func answerCard(_ answer: AskAnswer) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 11) {
                AIAvatar(size: 28)
                VStack(alignment: .leading, spacing: 1) {
                    Text("Answer").font(.system(size: 13.5, weight: .semibold))
                    Text(answer.meta).font(.system(size: 11.5)).foregroundStyle(.tertiary)
                }
                Spacer()
                if ask.isAsking {
                    ProgressView().controlSize(.small)
                } else {
                    Button { ClipboardExport.copy(plainText(answer.text)) } label: {
                        Image(systemName: "doc.on.doc").font(.system(size: 14))
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(.secondary)
                    .help("Copy answer")
                }
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 14)

            Divider()

            VStack(alignment: .leading, spacing: 12) {
                Text(LocalizedStringKey(answer.text))
                    .font(.system(size: 14))
                    .lineSpacing(3)
                    .foregroundStyle(.primary)
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)

                if let callout = answer.callout {
                    Callout(systemImage: "bolt.fill") {
                        Text(LocalizedStringKey(callout))
                            .font(.system(size: 13))
                    }
                }
            }
            .padding(18)
        }
        .background(Surface.card, in: RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous).stroke(Surface.separator, lineWidth: 0.5))
    }

    // MARK: Follow-ups

    private var followUps: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Follow up")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.secondary)
            FlowLayout(spacing: 8) {
                ForEach(ask.followUps, id: \.self) { suggestion in
                    SuggestionChip(text: suggestion) { ask.ask(suggestion) }
                }
            }
        }
    }

    // MARK: Composer

    private var composer: some View {
        HStack(spacing: 8) {
            TextField("Ask a quick question…", text: $ask.question, axis: .vertical)
                .textFieldStyle(.plain)
                .font(.system(size: 14))
                .lineLimit(1...4)
            Label("Answered entirely on-device", systemImage: "lock.fill")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Theme.green)
                .labelStyle(.titleAndIcon)
            Button { ask.ask() } label: {
                Image(systemName: "arrow.up")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 32, height: 32)
                    .background(Color.accentColor, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
            }
            .buttonStyle(.plain)
            .keyboardShortcut(.return, modifiers: [])
            .disabled(!ask.canAsk)
        }
        .padding(7)
        .background(Surface.card2, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 13, style: .continuous).stroke(Surface.separator, lineWidth: 0.5))
        .padding(.horizontal, 30)
        .padding(.vertical, 16)
        .frame(maxWidth: 820)
        .frame(maxWidth: .infinity)
    }

    /// Strip simple Markdown emphasis for clipboard copy.
    private func plainText(_ markdown: String) -> String {
        markdown.replacingOccurrences(of: "**", with: "").replacingOccurrences(of: "`", with: "")
    }
}
