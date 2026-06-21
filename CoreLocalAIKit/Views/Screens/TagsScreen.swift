//
//  TagsScreen.swift
//  CoreLocalAIKit
//
//  Tags — the auto-tagged library. Past analyses (HistoryStore) are mapped to
//  library items and indexed by tag; a facet rail on the left filters them, and a
//  card grid on the right shows each item with its locally-generated tags. Falls
//  back to a curated sample set when the history is still empty.
//

import SwiftUI

struct TagsScreen: View {
    @EnvironmentObject private var history: HistoryStore

    @State private var selectedFacet = "All items"
    @State private var query = ""

    private var allItems: [LibraryItem] { TagLibrary.items(from: history.items) }
    private var facets: [LibraryFacet] { TagLibrary.facets(for: allItems) }

    private var filteredItems: [LibraryItem] {
        allItems.filter { item in
            let matchesFacet = selectedFacet == "All items" || item.tags.contains(selectedFacet)
            let matchesQuery = query.isEmpty
                || item.title.localizedCaseInsensitiveContains(query)
                || item.tags.contains { $0.localizedCaseInsensitiveContains(query) }
            return matchesFacet && matchesQuery
        }
    }

    var body: some View {
        HStack(spacing: 0) {
            facetRail
                .frame(width: 210)
            Divider()
            itemsList
                .frame(maxWidth: .infinity)
        }
        .background(Surface.chrome)
    }

    // MARK: Facet rail

    private var facetRail: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass").font(.system(size: 14)).foregroundStyle(.tertiary)
                TextField("Filter library", text: $query)
                    .textFieldStyle(.plain)
                    .font(.system(size: 12.5))
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(Surface.card, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).stroke(Surface.separator, lineWidth: 0.5))
            .padding(.bottom, 12)

            ForEach(facets) { facet in
                facetRow(facet)
            }

            Divider().padding(.vertical, 12)
            HStack(alignment: .top, spacing: 7) {
                Image(systemName: "sparkles").font(.system(size: 12)).foregroundStyle(Color.accentColor)
                Text("Tags generated locally with NaturalLanguage")
                    .font(.system(size: 11)).foregroundStyle(.tertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 16)
        .frame(maxHeight: .infinity, alignment: .top)
    }

    private func facetRow(_ facet: LibraryFacet) -> some View {
        let isActive = selectedFacet == facet.name
        return Button {
            selectedFacet = facet.name
        } label: {
            HStack {
                Text(facet.name)
                    .font(.system(size: 13, weight: isActive ? .semibold : .medium))
                    .foregroundStyle(isActive ? AnyShapeStyle(Color.accentColor) : AnyShapeStyle(.primary))
                Spacer()
                Text("\(facet.count)")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(isActive ? AnyShapeStyle(Color.accentColor) : AnyShapeStyle(.tertiary))
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background {
                if isActive {
                    RoundedRectangle(cornerRadius: 7, style: .continuous).fill(Color.accentColor.opacity(0.14))
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    // MARK: Items

    private var itemsList: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Text(selectedFacet).font(.system(size: 12.5, weight: .semibold))
                Text("\(filteredItems.count) indexed · sorted by recent")
                    .font(.system(size: 11.5)).foregroundStyle(.tertiary)
                Spacer()
            }
            .padding(.horizontal, 22)
            .frame(height: 42)
            Divider()

            ScrollView {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                    ForEach(filteredItems) { TagCard(item: $0) }
                }
                .padding(22)
            }
        }
    }
}

// MARK: - Tag card

private struct TagCard: View {
    let item: LibraryItem

    @State private var hovering = false

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: item.kind == .code ? "swift" : "doc.text")
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(item.kind == .code ? Theme.accent : Color.accentColor)
                .frame(width: 34, height: 34)
                .background(Surface.card2, in: RoundedRectangle(cornerRadius: 9, style: .continuous))

            VStack(alignment: .leading, spacing: 2) {
                Text(item.title)
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                Text(item.subtitle)
                    .font(.system(size: 11.5))
                    .foregroundStyle(.tertiary)
                    .lineLimit(1)
                if !item.tags.isEmpty {
                    FlowLayout(spacing: 6) {
                        ForEach(item.tags, id: \.self) { Chip(text: $0, height: 22, fontSize: 11) }
                    }
                    .padding(.top, 8)
                }
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right").font(.system(size: 16, weight: .semibold)).foregroundStyle(.tertiary)
        }
        .padding(14)
        .background(hovering ? Surface.hover : Surface.card,
                    in: RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous).stroke(Surface.separator, lineWidth: 0.5))
        .offset(y: hovering ? -1 : 0)
        .onHover { hovering = $0 }
        .animation(.easeOut(duration: 0.12), value: hovering)
    }
}
