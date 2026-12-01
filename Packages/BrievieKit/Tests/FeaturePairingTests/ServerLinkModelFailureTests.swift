import BrievieCore
@testable import FeaturePairing
import Foundation
import Testing

/// What the link sheet shows when pairing fails, and its texts.
@MainActor
@Suite struct ServerLinkModelFailureTests {
    private let fixture = ServerLinkFixture()

    // MARK: - Failures

    /// A wrong proof, an unknown pairing, an expired or replayed challenge: `LiveBrievieServer` maps them all to
    /// `.invalidCode` (`LiveBrievieServerProofTests`), so the user reads one sentence for each.
    @Test func aRefusedProofClearsTheFieldAndKeepsTheOffer() async throws {
        fixture.server.proof = { throw ServerError.invalidCode }
        let model = try await fixture.offered()

        await fixture.submitAndWait(model)

        #expect(model.presentation == .offer(
            address: "brievie.example.nl", failure: PairingStrings.linkInvalidCode, isPairing: false
        ))
        #expect(model.code.isEmpty)
        fixture.expectNothingStored()
    }

    @Test(arguments: [ServerError.unreachable, .untrusted])
    func aConnectionLostAfterTheProofClearsTheField(error: ServerError) async throws {
        fixture.server.proof = { throw error }
        let model = try await fixture.offered()

        await fixture.submitAndWait(model)

        #expect(model.presentation == .offer(
            address: "brievie.example.nl", failure: PairingStrings.connectionLost, isPairing: false
        ))
        #expect(model.code.isEmpty)
    }

    @Test func anUnreachableServerKeepsTheCode() async throws {
        let model = try await fixture.offered(code: "ABCD-2345")
        fixture.server.challenge = { throw ServerError.unreachable }
        await fixture.submitAndWait(model)
        #expect(model.presentation == .offer(
            address: "brievie.example.nl", failure: PairingStrings.unreachable, isPairing: false
        ))
        #expect(model.code == "ABCD-2345")
        #expect(model.canSubmit)

        fixture.server.challenge = { throw ServerError.tooManyAttempts }
        await fixture.submitAndWait(model)
        #expect(model.presentation == .offer(
            address: "brievie.example.nl", failure: PairingStrings.tooManyAttempts, isPairing: false
        ))
        #expect(model.code == "ABCD-2345")

        fixture.server.challenge = { throw ServerError.other("http_404") }
        await fixture.submitAndWait(model)
        #expect(model.presentation == .offer(
            address: "brievie.example.nl", failure: PairingStrings.incompatible, isPairing: false
        ))
        #expect(model.code == "ABCD-2345")
        #expect(fixture.server.proofCalls == 0)
    }

    /// The server's public route refuses both the challenge and the proof with 403 `pair_at_home`.
    @Test func pairingFromOutsideAsksToPairAtHome() async throws {
        let model = try await fixture.offered(code: "ABCD-2345")

        fixture.server.challenge = { throw ServerError.other("pair_at_home") }
        await fixture.submitAndWait(model)
        #expect(model.presentation == .offer(
            address: "brievie.example.nl", failure: PairingStrings.pairAtHome, isPairing: false
        ))
        #expect(model.code == "ABCD-2345")

        fixture.server.challenge = { StubServer.nonce }
        fixture.server.proof = { throw ServerError.other("pair_at_home") }
        await fixture.submitAndWait(model)
        #expect(model.presentation == .offer(
            address: "brievie.example.nl", failure: PairingStrings.pairAtHome, isPairing: false
        ))
        #expect(PairingStrings.pairAtHome.hasPrefix("Koppel thuis of via je VPN."))
        fixture.expectNothingStored()
    }

    @Test func diagnosticTextNeverReachesTheUser() async throws {
        fixture.server.proof = { throw ServerError.other("http_503_secret_detail") }
        let model = try await fixture.offered()

        await fixture.submitAndWait(model)

        #expect(model.presentation == .offer(
            address: "brievie.example.nl", failure: PairingStrings.generic, isPairing: false
        ))
    }

    @Test func aCancelledPairingReturnsToTheIdleOffer() async throws {
        fixture.server.challenge = { throw CancellationError() }
        let model = try await fixture.offered()

        await fixture.submitAndWait(model)

        #expect(model.presentation == .offer(address: "brievie.example.nl", failure: nil, isPairing: false))
        #expect(fixture.paired.connections.isEmpty)
    }

    @Test func aPairingThatSucceededDespiteCancellationIsStillReported() async throws {
        fixture.server.proof = {
            withUnsafeCurrentTask { $0?.cancel() }
            return StubServer.device
        }
        let model = try await fixture.offered()

        await fixture.submitAndWait(model)

        #expect(fixture.paired.connections.count == 1)
        #expect(fixture.secrets.read(.deviceToken) != nil)
        #expect(model.presentation == nil)
    }

    // MARK: - Copy

    @Test func catalogAndCodeAgree() async throws {
        for (key, resolved) in PairingStrings.all {
            #expect(try CatalogParity.dutchValue(forKey: key, target: "FeaturePairing") == resolved, "\(key)")
        }
    }

    @Test func linkTextsUseTheAgreedWording() {
        #expect(PairingStrings.linkInvalid
            == "Deze link werkt niet. Maak op de webpagina een nieuwe koppelcode en open de link opnieuw.")
        #expect(PairingStrings.linkUnsupportedVersion
            == "Deze link komt van een nieuwere versie van Brievie. Werk de app bij en probeer het opnieuw.")
        #expect(PairingStrings.linkAlreadyPaired == "Deze telefoon is al gekoppeld met een Brievie-server. "
            + "Wil je een andere server gebruiken? Tik in Brievie op het tandwiel en dan op Ontkoppelen. "
            + "Open daarna de link opnieuw.")
    }
}
