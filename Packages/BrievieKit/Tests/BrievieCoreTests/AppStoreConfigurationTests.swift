import Foundation
import Testing

/// What App Review and the privacy label rest on: the Info.plist, the privacy manifest and the usage texts. They are
/// read from the source tree (`swift test` builds no app), so a change that breaks a promise fails CI.
@Suite struct AppStoreConfigurationTests {
    private static var repository: URL {
        var url = URL(fileURLWithPath: #filePath)
        for _ in 0..<5 { url.deleteLastPathComponent() } // Tests/BrievieCoreTests/File.swift -> repository
        return url
    }

    private static func plist(_ path: String) throws -> [String: Any] {
        let data = try Data(contentsOf: repository.appending(path: path))
        return try #require(try PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any])
    }

    /// The permissions the app really asks for, and nothing else: an unused one is a rejection.
    private static let usageKeys: Set<String> = [
        "NSCameraUsageDescription", "NSFaceIDUsageDescription", "NSCalendarsFullAccessUsageDescription",
        "NSLocalNetworkUsageDescription"
    ]

    @Test func infoPlistAsksOnlyForThePermissionsTheAppUses() throws {
        let info = try Self.plist("App/Info.plist")
        let declared = Set(info.keys.filter { $0.hasPrefix("NS") && $0.hasSuffix("UsageDescription") })

        #expect(declared == Self.usageKeys)
    }

    @Test func everyUsageTextExistsInDutchAndEnglish() throws {
        let data = try Data(contentsOf: Self.repository.appending(path: "App/InfoPlist.xcstrings"))
        let catalog = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        let strings = try #require(catalog["strings"] as? [String: [String: Any]])

        for key in Self.usageKeys.sorted() {
            let localizations = strings[key]?["localizations"] as? [String: [String: Any]]
            for language in ["nl", "en"] {
                let value = (localizations?[language]?["stringUnit"] as? [String: Any])?["value"] as? String
                #expect(value?.isEmpty == false, "\(key) has no \(language) text")
            }
        }
    }

    @Test func theAppTrustsNoCleartextAndDeclaresItsEncryption() throws {
        let info = try Self.plist("App/Info.plist")

        // The pinned-CA trust lives in code; the Info.plist must not loosen App Transport Security at all.
        #expect(info["NSAppTransportSecurity"] == nil)
        // HTTPS and Apple's own crypto only (see PairingProof): the standard exemption applies.
        #expect(info["ITSAppUsesNonExemptEncryption"] as? Bool == false)
    }

    @Test func iPadSupportsEveryOrientationSoNoFullScreenOptOutIsNeeded() throws {
        let info = try Self.plist("App/Info.plist")
        let ipad = info["UISupportedInterfaceOrientations~ipad"] as? [String] ?? []

        #expect(Set(ipad).count == 4)
        #expect(info["UIRequiresFullScreen"] == nil)
    }

    @Test func thePrivacyManifestDeclaresNoTrackingNoCollectionAndOnlyUserDefaults() throws {
        let manifest = try Self.plist("App/PrivacyInfo.xcprivacy")
        let apis = manifest["NSPrivacyAccessedAPITypes"] as? [[String: Any]] ?? []

        #expect(manifest["NSPrivacyTracking"] as? Bool == false)
        #expect((manifest["NSPrivacyTrackingDomains"] as? [Any])?.isEmpty == true)
        #expect((manifest["NSPrivacyCollectedDataTypes"] as? [Any])?.isEmpty == true)
        #expect(apis.map { $0["NSPrivacyAccessedAPIType"] as? String } == ["NSPrivacyAccessedAPICategoryUserDefaults"])
        #expect(apis.first?["NSPrivacyAccessedAPITypeReasons"] as? [String] == ["CA92.1"])
    }

    /// The other required-reason categories (file timestamps, boot time, disk space, active keyboards). The manifest
    /// declares only `UserDefaults`, so the code must not touch the others.
    @Test func theSourcesUseNoOtherRequiredReasonAPI() throws {
        let forbidden = [
            "systemUptime", "mach_absolute_time", "contentModificationDateKey", "creationDateKey",
            "fileModificationDate", "fileCreationDate", ".modificationDate", ".creationDate", "attributesOfFileSystem",
            "volumeAvailableCapacity", "systemFreeSize", "activeInputModes", "getattrlist", "fstat(", "stat("
        ]
        let roots = ["App", "Packages/BrievieKit/Sources"].map { Self.repository.appending(path: $0) }
        var checked = 0
        for root in roots {
            let files = try #require(FileManager.default.enumerator(at: root, includingPropertiesForKeys: nil))
            for case let url as URL in files where url.pathExtension == "swift" {
                let source = try String(contentsOf: url, encoding: .utf8)
                    .split(separator: "\n", omittingEmptySubsequences: false)
                    .filter { !$0.trimmingCharacters(in: .whitespaces).hasPrefix("//") }
                    .joined(separator: "\n")
                checked += 1
                for name in forbidden where source.contains(name) {
                    Issue.record("\(url.lastPathComponent) uses \(name): declare it in PrivacyInfo.xcprivacy")
                }
            }
        }
        #expect(checked > 100)
    }
}
