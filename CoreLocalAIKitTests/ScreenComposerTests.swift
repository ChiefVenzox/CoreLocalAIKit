//
//  ScreenComposerTests.swift
//  CoreLocalAIKitTests
//
//  Tests the on-device (no-LLM) multi-element screen composition.
//

import Testing
@testable import CoreLocalAIKit

struct ScreenComposerTests {

    private let composer = ScreenComposer()

    /// Collect all node types in the tree for easy assertions.
    private func types(in node: UINode) -> [String] {
        [node.type.lowercased()] + (node.children ?? []).flatMap { types(in: $0) }
    }

    @Test func composesLoginScreen() throws {
        let result = try #require(composer.compose(for: "a login screen and button checkbox and textbox"))
        #expect(result.title == "Login Screen")
        let kinds = types(in: result.node)
        #expect(kinds.contains("textfield"))   // email / password fields
        #expect(kinds.contains("toggle"))      // remember-me checkbox
        #expect(kinds.contains("button"))      // sign-in button
        #expect(result.code.contains("struct LoginScreen: View"))
    }

    @Test func composesSignUpScreen() throws {
        let result = try #require(composer.compose(for: "create a sign up form"))
        #expect(result.title == "Sign-Up Screen")
        #expect(types(in: result.node).filter { $0 == "textfield" }.count >= 2)
    }

    @Test func composesGenericMultiElement() throws {
        let result = try #require(composer.compose(for: "a card with a title, an image and a button"))
        let kinds = types(in: result.node)
        #expect(kinds.contains("image"))
        #expect(kinds.contains("button"))
    }

    @Test func singleComponentIsNotComposed() {
        // One element only → leave it to the curated catalog.
        #expect(composer.compose(for: "a liquid gradient button") == nil)
    }

    @Test func turkishLoginIsComposed() throws {
        let result = try #require(composer.compose(for: "giriş ekranı: e-posta, şifre ve giriş yap butonu"))
        #expect(result.title == "Login Screen")
    }
}
