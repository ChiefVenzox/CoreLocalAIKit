//
//  HistoryStore.swift
//  CoreLocalAIKit
//
//  Persists analysis history to disk as JSON in the app's Application Support
//  container. Observable so the sidebar and settings update live. Stays fully
//  local — nothing leaves the device.
//

import Foundation
import Combine

@MainActor
public final class HistoryStore: ObservableObject {

    @Published public private(set) var items: [LocalAIResult] = []

    private let fileURL: URL
    private let maxItems: Int

    /// - Parameter directoryURL: Override the storage directory (used by tests).
    ///   When `nil`, defaults to Application Support / CoreLocalAIKit.
    public init(directoryURL: URL? = nil, filename: String = "history.json", maxItems: Int = 50) {
        self.maxItems = maxItems
        let fm = FileManager.default
        let directory = directoryURL ?? Self.defaultDirectory(fm)
        try? fm.createDirectory(at: directory, withIntermediateDirectories: true)
        self.fileURL = directory.appendingPathComponent(filename)
        load()
    }

    // MARK: Mutations

    public func add(_ result: LocalAIResult) {
        items.insert(result, at: 0)
        if items.count > maxItems {
            items.removeLast(items.count - maxItems)
        }
        persist()
    }

    public func remove(_ result: LocalAIResult) {
        items.removeAll { $0.id == result.id }
        persist()
    }

    public func clear() {
        items.removeAll()
        persist()
    }

    // MARK: Disk

    private static func defaultDirectory(_ fm: FileManager) -> URL {
        let base = (try? fm.url(for: .applicationSupportDirectory,
                                in: .userDomainMask,
                                appropriateFor: nil,
                                create: true)) ?? fm.temporaryDirectory
        return base.appendingPathComponent("CoreLocalAIKit", isDirectory: true)
    }

    private func load() {
        guard let data = try? Data(contentsOf: fileURL) else { return }
        if let decoded = try? JSONDecoder().decode([LocalAIResult].self, from: data) {
            items = decoded
        }
    }

    private func persist() {
        guard let data = try? JSONEncoder().encode(items) else { return }
        try? data.write(to: fileURL, options: [.atomic])
    }
}
