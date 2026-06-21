//
//  LibraryItem.swift
//  CoreLocalAIKit
//
//  The auto-tagged "library" backing the Tags screen and the sidebar badge. Real
//  analyses (persisted in HistoryStore) map onto library items; when the history
//  is still empty we show a curated sample set so the screen reads like the
//  design's populated state on first launch.
//

import Foundation

/// One entry in the tagged library — a past analysis or a sample.
public struct LibraryItem: Identifiable, Hashable, Sendable {
    public enum Kind: Sendable { case code, doc }

    public let id: UUID
    public var kind: Kind
    public var title: String
    public var subtitle: String
    public var tags: [String]

    public init(id: UUID = UUID(), kind: Kind, title: String, subtitle: String, tags: [String]) {
        self.id = id
        self.kind = kind
        self.title = title
        self.subtitle = subtitle
        self.tags = tags
    }
}

/// A facet (tag filter) with its match count, e.g. "Networking · 12".
public struct LibraryFacet: Identifiable, Hashable, Sendable {
    public var id: String { name }
    public let name: String
    public let count: Int
}

public enum TagLibrary {

    /// Curated sample items mirroring the design's populated Tags screen.
    public static let samples: [LibraryItem] = [
        LibraryItem(kind: .code, title: "URLSession async wrapper", subtitle: "UserService.swift",
                    tags: ["Networking", "Concurrency"]),
        LibraryItem(kind: .doc, title: "NavigationSplitView", subtitle: "Apple Docs · SwiftUI",
                    tags: ["SwiftUI", "Navigation"]),
        LibraryItem(kind: .code, title: "Debounced search field", subtitle: "SearchBar.swift",
                    tags: ["SwiftUI", "Combine"]),
        LibraryItem(kind: .doc, title: "Migrating to SwiftData", subtitle: "Apple Docs · Article",
                    tags: ["Persistence", "SwiftData"]),
        LibraryItem(kind: .code, title: "Actor-isolated cache", subtitle: "ImageCache.swift",
                    tags: ["Concurrency", "Performance"]),
        LibraryItem(kind: .code, title: "Snapshot test helper", subtitle: "SnapshotTests.swift",
                    tags: ["Testing"]),
    ]

    /// Map persisted analyses onto library items, newest first.
    public static func items(from history: [LocalAIResult]) -> [LibraryItem] {
        guard !history.isEmpty else { return samples }
        return history.map { result in
            let isCode = result.category.localizedCaseInsensitiveContains("swift")
                || result.category.localizedCaseInsensitiveContains("code")
                || result.category.localizedCaseInsensitiveContains("networking")
                || result.category.localizedCaseInsensitiveContains("concurrency")
            return LibraryItem(
                id: result.id,
                kind: isCode ? .code : .doc,
                title: result.summary.isEmpty ? result.category : shortTitle(result.summary),
                subtitle: "\(result.category) · \(result.producedBy.title)",
                tags: Array(result.tags.prefix(3))
            )
        }
    }

    /// Build facets ("All items" + each tag with its count) from a set of items.
    public static func facets(for items: [LibraryItem]) -> [LibraryFacet] {
        var counts: [String: Int] = [:]
        for item in items {
            for tag in item.tags { counts[tag, default: 0] += 1 }
        }
        let tagFacets = counts
            .map { LibraryFacet(name: $0.key, count: $0.value) }
            .sorted { $0.count == $1.count ? $0.name < $1.name : $0.count > $1.count }
        return [LibraryFacet(name: "All items", count: items.count)] + tagFacets
    }

    private static func shortTitle(_ summary: String) -> String {
        let firstSentence = summary.split(separator: ".").first.map(String.init) ?? summary
        return String(firstSentence.prefix(48))
    }
}
