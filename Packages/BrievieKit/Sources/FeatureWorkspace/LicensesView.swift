#if os(iOS)
import SwiftUI

/// Instellingen → Licenties: the licence of the app itself and of the packages linked into it. Dumb: the texts come
/// from `LicenseCatalog` and the bundled files.
struct LicensesView: View {
    var body: some View {
        List {
            Section {
                Text("licenses.intro", bundle: .module)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section {
                row(LicenseCatalog.app)
            } header: {
                Text("licenses.section.app", bundle: .module)
            }
            Section {
                ForEach(LicenseCatalog.packages) { row($0) }
            } header: {
                Text("licenses.section.parts", bundle: .module)
            } footer: {
                Text("licenses.footer.symbols", bundle: .module)
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(Text("licenses.title", bundle: .module))
        .navigationBarTitleDisplayMode(.inline)
    }

    private func row(_ entry: LicenseEntry) -> some View {
        NavigationLink {
            LicenseDetailView(entry: entry)
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.name)
                Text(entry.licenseName)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityElement(children: .combine)
        }
    }
}

/// The full text of one entry: who made it, where the source is, and the licence as the package ships it.
struct LicenseDetailView: View {
    let entry: LicenseEntry

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                if let copyright = entry.copyright {
                    Text(copyright).font(.subheadline)
                }
                if let url = entry.sourceURL {
                    Link(destination: url) {
                        Text("licenses.source", bundle: .module)
                    }
                }
                // Selectable, and it grows with the text size like everything else.
                Text(entry.text)
                    .font(.caption.monospaced())
                    .textSelection(.enabled)
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .navigationTitle(entry.name)
        .navigationBarTitleDisplayMode(.inline)
    }
}

#if DEBUG
#Preview("Licences") {
    NavigationStack { LicensesView() }
}

#Preview("Licence text") {
    NavigationStack { LicenseDetailView(entry: LicenseCatalog.packages[0]) }
}
#endif
#endif
