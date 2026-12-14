@testable import BrievieCore
@testable import FeatureDocuments
import Foundation
import Testing

/// "Er ging iets mis" tells the user nothing when the real cause is an app and server that do not match.
@MainActor
@Suite struct IncompatibleMessageTests {
    @Test func anIncompatibleOrUnsupportedAnswerExplainsTheVersions() {
        #expect(DocumentsModel.message(for: .incompatible) == DocumentStrings.incompatible)
        #expect(DocumentsModel.message(for: .notSupported) == DocumentStrings.incompatible)
        #expect(DocumentsModel.message(for: .failed) == DocumentStrings.generic)
    }

    @Test func theMessageIsPlainDutch() {
        #expect(DocumentStrings.incompatible.contains("Werk de app of de server bij"))
    }
}
