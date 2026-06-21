//
//  LocalAIModel.swift
//  CoreLocalAIKit
//
//  The single protocol every local provider conforms to. By keeping the
//  surface this small, the UI never needs to know whether it is talking to the
//  mock engine, a Core ML model, or a future on-device Core AI model.
//

import Foundation

/// A provider capable of analyzing text fully on-device.
public protocol LocalAIModel: Sendable {
    /// Analyze the given input and return a structured result.
    ///
    /// - Parameter input: Raw Swift source, notes, or free text.
    /// - Returns: A populated ``LocalAIResult``.
    /// - Throws: ``LocalAIError`` when the provider cannot complete the request.
    func analyze(_ input: String) async throws -> LocalAIResult
}

/// Errors that a local provider may surface to the UI.
public enum LocalAIError: LocalizedError, Equatable {
    /// The input was empty or only whitespace.
    case emptyInput
    /// A provider has no implementation path compiled in (e.g. the SDK or
    /// model isn't available in this build). All shipping backends are real;
    /// this is only hit on platforms missing the underlying framework.
    case providerUnavailable(ModelMode)
    /// An implemented provider exists but is unavailable at runtime
    /// (e.g. Apple Intelligence is off, downloading, or unsupported).
    case modelUnavailable(mode: ModelMode, reason: String)
    /// The provider produced output that could not be interpreted.
    case malformedResponse

    public var errorDescription: String? {
        switch self {
        case .emptyInput:
            return "Nothing to analyze. Paste some Swift code or notes first."
        case .providerUnavailable(let mode):
            return "\(mode.title) is not available in this build. "
                + "The app can continue with another local backend."
        case .modelUnavailable(let mode, let reason):
            return "\(mode.title) is unavailable: \(reason)"
        case .malformedResponse:
            return "The model returned a response that couldn't be parsed. Try again."
        }
    }
}
