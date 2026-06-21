//
//  HistoryStoreTests.swift
//  CoreLocalAIKitTests
//
//  Tests that history persists to disk and reloads correctly.
//

import Foundation
import Testing
@testable import CoreLocalAIKit

@MainActor
struct HistoryStoreTests {

    private func temporaryDirectory() -> URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent("CoreLocalAIKitTests-\(UUID().uuidString)", isDirectory: true)
    }

    @Test func persistsAndReloads() {
        let directory = temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }

        let store = HistoryStore(directoryURL: directory, filename: "history.json")
        #expect(store.items.isEmpty)

        let result = LocalAIResult(summary: "summary", category: "category", tags: ["a"], suggestions: [])
        store.add(result)
        #expect(store.items.count == 1)

        // A fresh store pointed at the same file should see the persisted item.
        let reloaded = HistoryStore(directoryURL: directory, filename: "history.json")
        #expect(reloaded.items.count == 1)
        #expect(reloaded.items.first?.summary == "summary")
    }

    @Test func respectsMaxItems() {
        let directory = temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }

        let store = HistoryStore(directoryURL: directory, filename: "history.json", maxItems: 3)
        for i in 0..<5 {
            store.add(LocalAIResult(summary: "s\(i)", category: "c", tags: [], suggestions: []))
        }
        #expect(store.items.count == 3)
        // Newest first.
        #expect(store.items.first?.summary == "s4")
    }

    @Test func clearRemovesEverything() {
        let directory = temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }

        let store = HistoryStore(directoryURL: directory, filename: "history.json")
        store.add(LocalAIResult(summary: "s", category: "c", tags: [], suggestions: []))
        store.clear()
        #expect(store.items.isEmpty)

        let reloaded = HistoryStore(directoryURL: directory, filename: "history.json")
        #expect(reloaded.items.isEmpty)
    }
}
