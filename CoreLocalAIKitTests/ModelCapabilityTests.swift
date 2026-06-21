//
//  ModelCapabilityTests.swift
//  CoreLocalAIKitTests
//

import Testing
@testable import CoreLocalAIKit

struct ModelCapabilityTests {

    @Test func mockCapabilityIsAlwaysReady() {
        let capability = ModelMode.mock.capability

        #expect(capability.mode == .mock)
        #expect(capability.isReady)
        #expect(capability.status == .ready)
    }

    @Test func coreMLCapabilityTracksProviderReadiness() {
        let capability = ModelMode.coreML.capability

        #expect(capability.mode == .coreML)
        #expect(capability.isReady == CoreMLProvider.isReady)
        #expect(!capability.detail.isEmpty)
    }

    @Test func coreAICapabilityDescribesFoundationModelsIntegration() {
        let capability = ModelMode.coreAI.capability

        #expect(capability.mode == .coreAI)
        #expect(capability.isNewSystem)
        #expect(capability.title == "Core AI")
        #expect(!capability.detail.isEmpty)
    }
}
