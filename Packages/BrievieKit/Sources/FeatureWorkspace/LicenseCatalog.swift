import Foundation

/// One entry of Instellingen → Licenties: the app itself or a package that is linked into it.
struct LicenseEntry: Identifiable, Equatable {
    /// The `Package.resolved` identity of a package, or `brievie` for the app itself.
    let id: String
    let name: String
    /// The SPDX name shown under the entry's name.
    let licenseName: String
    /// The copyright line the package's own notice carries; `nil` when it has none of its own.
    let copyright: String?
    /// Where the code lives. The AGPL asks for an offer of the source: the app's entry links to it.
    let sourceAddress: String
    /// The bundled files that make the text: licence first, then the package's notice.
    let resources: [String]

    var sourceURL: URL? { URL(string: sourceAddress) }

    /// The text of the entry, read from the bundle; empty when a file is missing (a test keeps that from happening).
    var text: String {
        resources
            .compactMap { name in
                Bundle.module.url(forResource: name, withExtension: "txt")
                    .flatMap { try? String(contentsOf: $0, encoding: .utf8) }
            }
            .joined(separator: "\n\n----------------------------------------\n\n")
    }
}

/// The licences of what ships in the app. The packages listed here are the ones linked into the binary
/// (`BrievieAPI` imports `OpenAPIRuntime`, `OpenAPIURLSession` and `HTTPTypes`; the URLSession transport uses
/// `DequeModule` of swift-collections). `LicenseCatalogTests` compares both lists with `Package.resolved`, so a
/// package that Dependabot adds must be placed here (shipped) or in `buildOnly` (tools of the build).
enum LicenseCatalog {
    static let app = LicenseEntry(
        id: "brievie",
        name: "Brievie",
        licenseName: "AGPL-3.0-or-later",
        copyright: "Copyright © 2026 Stijn van de Pol",
        sourceAddress: "https://github.com/stijnvandepol/Brievie_ios",
        resources: ["License-AGPL-3.0"]
    )

    static let packages: [LicenseEntry] = [
        LicenseEntry(
            id: "swift-openapi-runtime",
            name: "swift-openapi-runtime",
            licenseName: "Apache-2.0",
            copyright: "Copyright 2023 The SwiftOpenAPIGenerator Project",
            sourceAddress: "https://github.com/apple/swift-openapi-runtime",
            resources: ["License-Apache-2.0", "Notice-swift-openapi-runtime"]
        ),
        LicenseEntry(
            id: "swift-openapi-urlsession",
            name: "swift-openapi-urlsession",
            licenseName: "Apache-2.0",
            copyright: "Copyright 2023 The SwiftOpenAPIGenerator Project",
            sourceAddress: "https://github.com/apple/swift-openapi-urlsession",
            resources: ["License-Apache-2.0", "Notice-swift-openapi-urlsession"]
        ),
        LicenseEntry(
            id: "swift-http-types",
            name: "swift-http-types",
            licenseName: "Apache-2.0",
            copyright: "Copyright 2023 The Swift HTTP Types Project",
            sourceAddress: "https://github.com/apple/swift-http-types",
            resources: ["License-Apache-2.0", "Notice-swift-http-types"]
        ),
        LicenseEntry(
            id: "swift-collections",
            name: "swift-collections",
            licenseName: "Apache-2.0 with Runtime Library Exception",
            copyright: "Copyright Apple Inc. and the Swift project authors",
            sourceAddress: "https://github.com/apple/swift-collections",
            resources: ["License-swift-collections"]
        )
    ]

    /// Packages in `Package.resolved` that only run while the app is built (the OpenAPI code generator and what it
    /// needs). They end up in no binary, so they get no entry. Licences: Apache-2.0 (the Apple packages) and MIT
    /// (OpenAPIKit, Yams); see `docs/DECISIONS.md`, "Licences".
    static let buildOnly: Set<String> = [
        "swift-openapi-generator", "openapikit", "yams", "swift-argument-parser", "swift-algorithms", "swift-numerics"
    ]
}
