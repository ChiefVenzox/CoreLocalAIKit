//
//  SummarizeScreen.swift
//  CoreLocalAIKit
//
//  Summarize — long text → a short TL;DR plus key points, produced on-device.
//  Split layout: editable source on the left, the summary on the right with a
//  Brief / Standard / Detailed segment. Wired to SummarizeViewModel
//  (SummaryExtractor + TextAnalyzer).
//

import SwiftUI

struct SummarizeScreen: View {
    @EnvironmentObject private var model: SummarizeViewModel

    var body: some View {
        HStack(spacing: 0) {
            sourcePane.frame(maxWidth: .infinity)
            Divider()
            outputPane.frame(maxWidth: .infinity)
        }
        .background(Surface.chrome)
    }

    // MARK: Left — source

    private var sourcePane: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Text("Source").font(.system(size: 12.5, weight: .semibold))
                Text("\(model.sourceWordCount) words · pasted text")
                    .font(.system(size: 11.5)).foregroundStyle(.tertiary)
                Spacer()
            }
            .padding(.horizontal, 22)
            .frame(height: 42)
            Divider()

            TextEditor(text: $model.source)
                .font(.system(size: 13.5))
                .lineSpacing(5)
                .scrollContentBackground(.hidden)
                .padding(.horizontal, 18)
                .padding(.vertical, 14)
                .frame(maxHeight: .infinity)
        }
    }

    // MARK: Right — output

    private var outputPane: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 10) {
                    SegmentedControl(options: SummaryDetail.allCases,
                                     selection: $model.detail,
                                     label: { $0.label })
                    Spacer()
                    Label("On-device", systemImage: "sparkles")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Theme.green)
                }

                summaryCard
            }
            .padding(.horizontal, 22)
            .padding(.vertical, 18)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var summaryCard: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 10) {
                SectionLabel(text: "TL;DR", systemImage: "bolt.fill")
                Text(model.tldr.isEmpty ? "Nothing to summarize yet." : model.tldr)
                    .font(.system(size: 14.5))
                    .lineSpacing(5)
                    .foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if !model.keyPoints.isEmpty {
                VStack(alignment: .leading, spacing: 11) {
                    SectionLabel(text: "Key points")
                    ForEach(Array(model.keyPoints.enumerated()), id: \.offset) { _, point in
                        HStack(alignment: .top, spacing: 10) {
                            Circle().fill(Color.accentColor).frame(width: 6, height: 6).padding(.top, 7)
                            Text(point)
                                .font(.system(size: 13.5)).lineSpacing(4)
                                .foregroundStyle(.primary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            }

            Divider()
            HStack {
                Text("Compressed \(model.sourceWordCount) → \(model.summaryWordCount) words · \(model.reductionPercent)% reduction")
                    .font(.system(size: 11.5)).foregroundStyle(.tertiary)
                Spacer()
                Button { ClipboardExport.copy(copyText) } label: {
                    Image(systemName: "doc.on.doc").font(.system(size: 14))
                }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
                .help("Copy summary")
            }
        }
        .padding(20)
        .background(Surface.card, in: RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous).stroke(Surface.separator, lineWidth: 0.5))
    }

    private var copyText: String {
        ([model.tldr] + model.keyPoints.map { "• \($0)" }).joined(separator: "\n")
    }
}
