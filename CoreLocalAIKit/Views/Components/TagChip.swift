//
//  TagChip.swift
//  CoreLocalAIKit
//
//  A compact pill used to display a single tag.
//

import SwiftUI

struct TagChip: View {
    let text: String
    var systemImage: String? = nil

    var body: some View {
        HStack(spacing: 4) {
            if let systemImage {
                Image(systemName: systemImage)
                    .imageScale(.small)
            }
            Text(text)
                .font(.caption)
                .fontWeight(.medium)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 3)
        .background(Color.accentColor.opacity(0.14), in: Capsule())
        .foregroundStyle(Color.accentColor)
        .overlay(Capsule().stroke(Color.accentColor.opacity(0.25), lineWidth: 0.5))
    }
}
