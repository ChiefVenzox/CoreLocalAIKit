//
//  UINodeTests.swift
//  CoreLocalAIKitTests
//
//  Tests the declarative UI pipeline: decoding model-style JSON into a UINode
//  tree and generating matching SwiftUI source.
//

import Foundation
import Testing
@testable import CoreLocalAIKit

struct UINodeTests {

    @Test func decodesLenientJSON() throws {
        let json = """
        ```json
        {
          "type": "vstack",
          "spacing": 12,
          "modifiers": [{ "name": "padding", "value": 16 }],
          "children": [
            { "type": "text", "text": "Welcome", "modifiers": [{ "name": "font", "text": "title" }, { "name": "bold" }] },
            { "type": "button", "text": "Continue", "modifiers": [
                { "name": "gradient", "colors": [{ "red": 0.2, "green": 0.48, "blue": 0.95 }] },
                { "name": "cornerRadius", "value": 12 }
            ]}
          ]
        }
        ```
        """
        let cleaned = FreeFormJSONExtractor.extract(json)
        let data = try #require(cleaned.data(using: .utf8))
        let node = try JSONDecoder().decode(UINode.self, from: data)

        #expect(node.type == "vstack")
        #expect(node.children?.count == 2)
        #expect(node.children?.first?.text == "Welcome")
        // Missing opacity defaults to 1 via lenient decoding.
        let gradient = node.children?.last?.modifiers?.first
        #expect(gradient?.colors?.first?.opacity == 1)
    }

    @Test func generatesMatchingCode() {
        let node = UINode(
            type: "vstack",
            spacing: 12,
            modifiers: [UIMod("padding", value: 16)],
            children: [
                UINode(type: "text", text: "Hello",
                       modifiers: [UIMod("font", text: "title"), UIMod("bold")]),
                UINode(type: "button", text: "Tap me",
                       modifiers: [UIMod("cornerRadius", value: 12)])
            ]
        )
        let code = UINodeCodeWriter.code(for: node)

        #expect(code.contains("struct GeneratedView: View"))
        #expect(code.contains("VStack(alignment: .leading, spacing: 12)"))
        #expect(code.contains("Text(\"Hello\")"))
        #expect(code.contains(".font(.title)"))
        #expect(code.contains(".fontWeight(.bold)"))
        #expect(code.contains("Button(\"Tap me\")"))
        #expect(code.contains(".clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))"))
    }

    @Test func unknownNodeFallsBackGracefully() {
        let node = UINode(type: "totallyUnknown", text: "fallback")
        let code = UINodeCodeWriter.code(for: node)
        #expect(code.contains("Text(\"fallback\")"))
    }
}

/// Test shim mirroring the provider's JSON extraction without importing
/// FoundationModels (which may be unavailable in the test environment).
enum FreeFormJSONExtractor {
    static func extract(_ raw: String) -> String {
        var text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if let fence = text.range(of: "```") {
            text = String(text[fence.upperBound...])
            if text.hasPrefix("json") { text = String(text.dropFirst(4)) }
            if let close = text.range(of: "```") { text = String(text[..<close.lowerBound]) }
        }
        if let open = text.firstIndex(of: "{"), let close = text.lastIndex(of: "}") {
            return String(text[open...close])
        }
        return text
    }
}
