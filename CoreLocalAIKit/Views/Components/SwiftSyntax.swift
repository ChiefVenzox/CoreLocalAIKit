//
//  SwiftSyntax.swift
//  CoreLocalAIKit
//
//  A tiny, single-pass Swift highlighter ported from the design handoff's
//  `highlightSwift` tokenizer. It returns an `AttributedString` so code reads
//  with the same keyword / type / string / number / comment coloring the mock
//  used, adapted to light & dark via paired token colors.
//

import SwiftUI

enum SwiftSyntax {

    private static let keywords: Set<String> = [
        "import", "struct", "class", "enum", "protocol", "extension", "func", "var",
        "let", "return", "if", "else", "guard", "for", "in", "while", "switch",
        "case", "default", "some", "async", "await", "try", "throws", "self",
        "init", "private", "public", "static", "where", "do", "catch", "nil",
        "true", "false"
    ]

    // Token colors mirror the handoff (`.tok-*`), paired for light/dark.
    private static let kwColor   = Color.dynamic(light: Color(hex: "#C879D6"), dark: Color(hex: "#E08FE0"))
    private static let typeColor = Color.dynamic(light: Color(hex: "#4FB3D9"), dark: Color(hex: "#6FD0F0"))
    private static let strColor  = Color.dynamic(light: Color(hex: "#5FB87A"), dark: Color(hex: "#7FD49A"))
    private static let numColor  = Color.dynamic(light: Color(hex: "#E0975A"), dark: Color(hex: "#F0A968"))

    /// Highlight `code` into an `AttributedString` using the given monospaced size.
    static func highlight(_ code: String, size: CGFloat = 12.5) -> AttributedString {
        let baseFont = Font.system(size: size, design: .monospaced)
        var result = AttributedString()

        let scalars = Array(code)
        var i = 0
        let n = scalars.count

        func append(_ text: String, color: Color? = nil, italic: Bool = false) {
            guard !text.isEmpty else { return }
            var piece = AttributedString(text)
            piece.font = italic ? baseFont.italic() : baseFont
            if let color { piece.foregroundColor = color } else { piece.foregroundColor = .primary }
            result += piece
        }

        func isIdentStart(_ c: Character) -> Bool { c == "_" || c.isLetter }
        func isIdent(_ c: Character) -> Bool { c == "_" || c.isLetter || c.isNumber }

        while i < n {
            let c = scalars[i]

            // Line comment: // …
            if c == "/", i + 1 < n, scalars[i + 1] == "/" {
                var j = i
                while j < n, scalars[j] != "\n" { j += 1 }
                append(String(scalars[i..<j]), color: .secondary, italic: true)
                i = j
                continue
            }

            // String literal: "…" with escape handling.
            if c == "\"" {
                var j = i + 1
                while j < n {
                    if scalars[j] == "\\", j + 1 < n { j += 2; continue }
                    if scalars[j] == "\"" { j += 1; break }
                    j += 1
                }
                append(String(scalars[i..<j]), color: strColor)
                i = j
                continue
            }

            // Attribute / property wrapper: @State, @MainActor, …
            if c == "@" {
                var j = i + 1
                while j < n, scalars[j].isLetter { j += 1 }
                append(String(scalars[i..<j]), color: kwColor)
                i = j
                continue
            }

            // Identifier or keyword.
            if isIdentStart(c) {
                var j = i
                while j < n, isIdent(scalars[j]) { j += 1 }
                let word = String(scalars[i..<j])
                if keywords.contains(word) {
                    append(word, color: kwColor)
                } else if let first = word.first, first.isUppercase {
                    append(word, color: typeColor)
                } else {
                    append(word)
                }
                i = j
                continue
            }

            // Number.
            if c.isNumber {
                var j = i
                while j < n, scalars[j].isNumber || scalars[j] == "." { j += 1 }
                append(String(scalars[i..<j]), color: numColor)
                i = j
                continue
            }

            // Any other single character (punctuation, whitespace).
            append(String(c))
            i += 1
        }

        return result
    }
}

/// A code well (`pre.code`): monospaced, syntax-highlighted, on the inset
/// `--code-bg` surface, with an optional Copy affordance.
struct CodeBlockView: View {
    let code: String
    var size: CGFloat = 12.5
    var showsCopy: Bool = false
    var language: String = "SwiftUI"

    @State private var copied = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if showsCopy {
                HStack {
                    Text(language)
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(.tertiary)
                    Spacer()
                    Button {
                        ClipboardExport.copy(code)
                        copied = true
                    } label: {
                        Label(copied ? "Copied" : "Copy", systemImage: copied ? "checkmark" : "doc.on.doc")
                            .font(.system(size: 11, weight: .medium))
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(copied ? Theme.green : .secondary)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                Divider()
            }
            ScrollView(.horizontal, showsIndicators: false) {
                Text(SwiftSyntax.highlight(code, size: size))
                    .lineSpacing(3)
                    .textSelection(.enabled)
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .background(Surface.code, in: RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                .stroke(Surface.separator, lineWidth: 0.5)
        )
    }
}
