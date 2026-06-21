//
//  ClipboardExport.swift
//  CoreLocalAIKit
//
//  Tiny AppKit helpers for copying results to the pasteboard and exporting them
//  to a file via the standard macOS save panel.
//

import AppKit

enum ClipboardExport {

    /// Copy plain text to the system pasteboard.
    static func copy(_ text: String) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)
    }

    /// Present a save panel and write `text` to the chosen Markdown file.
    static func exportMarkdown(_ text: String, suggestedName: String = "analysis.md") {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = suggestedName
        panel.allowedContentTypes = [.init(filenameExtension: "md") ?? .plainText]
        panel.canCreateDirectories = true
        panel.title = "Export Analysis"

        panel.begin { response in
            guard response == .OK, let url = panel.url else { return }
            try? text.data(using: .utf8)?.write(to: url, options: [.atomic])
        }
    }
}
