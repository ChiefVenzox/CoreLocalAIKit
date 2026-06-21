//
//  ComponentGeneratorTests.swift
//  CoreLocalAIKitTests
//
//  Tests the natural-language → SwiftUI component generation across kinds.
//

import Testing
@testable import CoreLocalAIKit

struct ComponentGeneratorTests {

    private let generator = ComponentGenerator()

    // MARK: Buttons

    @Test func generatesLiquidGradientButton() throws {
        let component = try #require(generator.component(for: "I want a liquid gradient button"))
        #expect(component.spec.kind == .button)
        #expect(component.spec.buttonStyle == .liquidGradient)
        #expect(component.code.contains("struct LiquidGradientButton: View"))
        #expect(component.code.contains("LinearGradient"))
    }

    @Test func picksUpQuotedLabel() throws {
        let component = try #require(generator.component(for: #"a pill button labeled "Sign In""#))
        #expect(component.spec.buttonStyle == .pill)
        #expect(component.spec.label == "Sign In")
        #expect(component.code.contains("\"Sign In\""))
    }

    @Test func detectsRequestedColor() throws {
        let component = try #require(generator.component(for: "a green outline button"))
        #expect(component.spec.buttonStyle == .outline)
        let accent = component.spec.accent
        #expect(accent.green > accent.red)
        #expect(accent.green > accent.blue)
    }

    @Test func understandsTurkishButtonKeyword() throws {
        let component = try #require(generator.component(for: "neon bir buton istiyorum"))
        #expect(component.spec.kind == .button)
        #expect(component.spec.buttonStyle == .neon)
    }

    @Test func honorsEffectsAndRadius() throws {
        let component = try #require(generator.component(for: "a white button with hover and perfect radius"))
        #expect(component.spec.kind == .button)
        #expect(component.spec.hover == true)
        #expect(component.spec.cornerRadius >= 999)        // perfect radius → capsule
        #expect(component.code.contains(".onHover"))
        #expect(component.code.contains("@State private var isHovering"))
    }

    @Test func parsesExplicitRadiusNumber() throws {
        let component = try #require(generator.component(for: "a button with radius 30"))
        #expect(component.spec.cornerRadius == 30)
    }

    // MARK: Other kinds

    @Test func generatesChecklist() throws {
        let component = try #require(generator.component(for: "a checklist"))
        #expect(component.spec.kind == .checklist)
        #expect(!component.spec.items.isEmpty)
        #expect(component.code.contains("struct ChecklistView: View"))
    }

    @Test func generatesTabBar() throws {
        let component = try #require(generator.component(for: "a tab bar"))
        #expect(component.spec.kind == .tabBar)
        #expect(component.spec.items.allSatisfy { $0.systemImage != nil })
        #expect(component.code.contains("struct CustomTabBar: View"))
    }

    @Test func generatesNavigationList() throws {
        let component = try #require(generator.component(for: "a navigation list"))
        #expect(component.spec.kind == .navigationList)
        #expect(component.code.contains("NavigationStack"))
    }

    @Test func parsesProvidedItems() throws {
        let component = try #require(generator.component(for: "a tab bar with Home, Search, Profile"))
        #expect(component.spec.items.count == 3)
        #expect(component.spec.items.first?.title == "Home")
        #expect(component.spec.items.first?.systemImage == "house.fill")
    }

    @Test func understandsTurkishKinds() throws {
        let checklist = try #require(generator.component(for: "bir görev listesi yap"))
        #expect(checklist.spec.kind == .checklist)

        let tabBar = try #require(generator.component(for: "alt menü sekme çubuğu"))
        #expect(tabBar.spec.kind == .tabBar)
    }

    @Test func ignoresNonComponentInput() {
        #expect(generator.component(for: "summarize this paragraph about the weather") == nil)
    }

    // MARK: Engine integration

    @Test func engineEnrichesResultWithComponent() async throws {
        let engine = LocalAIEngine()
        let result = try await engine.analyze("a glass button")
        #expect(result.component != nil)
        #expect(result.category == "UI Component")
        #expect(result.tags.contains("SwiftUI"))
    }
}
