@testable import FeatureWorkspace
import Foundation
import Testing

/// The licence screen must keep up with the packages: a package that arrives in `Package.resolved` without an
/// entry (or a note that it only runs at build time) fails here, and so fails CI.
@Suite struct LicenseCatalogTests {
    private static func resolvedIdentities(sourceFile: String = #filePath) throws -> Set<String> {
        var url = URL(fileURLWithPath: sourceFile)
        for _ in 0..<3 { url.deleteLastPathComponent() } // Tests/FeatureWorkspaceTests/File.swift -> package root
        let data = try Data(contentsOf: url.appending(path: "Package.resolved"))
        let object = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        let pins = object?["pins"] as? [[String: Any]] ?? []
        return Set(pins.compactMap { $0["identity"] as? String })
    }

    @Test func everyPackageInPackageResolvedIsShippedOrBuildOnly() throws {
        let resolved = try Self.resolvedIdentities()
        let shipped = Set(LicenseCatalog.packages.map(\.id))

        #expect(!resolved.isEmpty, "Package.resolved was not found or has no pins")
        #expect(resolved.subtracting(shipped).subtracting(LicenseCatalog.buildOnly).isEmpty,
                "A package has neither a licence entry nor a build-only note")
        #expect(shipped.isSubset(of: resolved), "An entry names a package that is no longer resolved")
        #expect(shipped.isDisjoint(with: LicenseCatalog.buildOnly))
    }

    @Test func everyEntryHasLicenceTextAndASourceLink() {
        for entry in [LicenseCatalog.app] + LicenseCatalog.packages {
            #expect(entry.text.count > 1_000, "\(entry.id) has no licence text")
            #expect(!entry.licenseName.isEmpty)
            #expect(entry.sourceURL?.scheme == "https", "\(entry.id) has no https source link")
        }
    }

    @Test func aPackageWithANoticeShowsTheNoticeAfterTheLicence() {
        let text = LicenseCatalog.packages.first { $0.id == "swift-openapi-runtime" }?.text ?? ""

        #expect(text.contains("Apache License"))
        #expect(text.contains("The SwiftOpenAPIGenerator Project"))
    }

    @Test func aCopyrightLineOfAPackageWithANoticeIsInItsNotice() {
        for entry in LicenseCatalog.packages where entry.resources.contains(where: { $0.hasPrefix("Notice-") }) {
            #expect(entry.copyright.map(entry.text.contains) == true, "\(entry.id): copyright not in its notice")
        }
    }

    @Test func theAppEntryIsTheAGPLAndEqualsTheRepositoryLicence() throws {
        var root = URL(fileURLWithPath: #filePath)
        for _ in 0..<5 { root.deleteLastPathComponent() } // Tests/FeatureWorkspaceTests/File.swift -> repository
        let repository = try String(contentsOf: root.appending(path: "LICENSE"), encoding: .utf8)

        #expect(LicenseCatalog.app.licenseName == "AGPL-3.0-or-later")
        #expect(LicenseCatalog.app.text == repository, "Copy LICENSE to Resources/License-AGPL-3.0.txt")
    }
}
