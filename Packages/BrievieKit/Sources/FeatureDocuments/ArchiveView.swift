#if os(iOS)
import BrievieCore
import BrievieScan
import BrievieUI
import PhotosUI
import SwiftUI

/// "Archief": "12 documenten", the filters in a sheet, the list newest first. The + ("Document toevoegen")
/// scans an own document; the round scan button of Inbox and Mijn post stays letters only.
public struct ArchiveView<Destination: View>: View {
    @Bindable private var model: ArchiveModel
    private let scanModel: ScanFlowModel
    /// For the camera question before the scanner (the post list asks it the same way).
    private let cameraList: DocumentsModel
    private let canAdd: Bool
    private let destination: (UUID) -> Destination
    @State private var showsScanner = false
    @State private var showsPhotoPicker = false
    @State private var pickedPhotos: [PhotosPickerItem] = []

    public init(
        model: ArchiveModel, scanModel: ScanFlowModel, cameraList: DocumentsModel, canAdd: Bool,
        @ViewBuilder destination: @escaping (UUID) -> Destination
    ) {
        self.model = model
        self.scanModel = scanModel
        self.cameraList = cameraList
        self.canAdd = canAdd
        self.destination = destination
    }

    public var body: some View {
        List {
            content
        }
        .listStyle(.insetGrouped)
        .navigationTitle(DocumentStrings.archiveTitle)
        .navigationBarTitleDisplayMode(.large)
        .toolbar { toolbar }
        .refreshable { await model.load() }
        .task { await model.load() }
        .sheet(isPresented: $model.showsFilters) {
            ArchiveFilterSheet(model: model)
        }
        .fullScreenCover(isPresented: $showsScanner) {
            DocumentScannerView(
                onFinish: { pages in
                    showsScanner = false
                    start(pages)
                },
                onCancel: { showsScanner = false }
            )
            .ignoresSafeArea()
        }
        .photosPicker(
            isPresented: $showsPhotoPicker, selection: $pickedPhotos, maxSelectionCount: 30, matching: .images
        )
        .onChange(of: pickedPhotos) { _, items in
            guard !items.isEmpty else { return }
            pickedPhotos = []
            Task { start(await PhotoPages.load(items)) }
        }
        .navigationDestination(
            isPresented: Binding(get: { scanModel.isPresented }, set: { if !$0 { scanModel.discard() } })
        ) {
            ScanFlowView(model: scanModel)
                .sheet(isPresented: Bindable(scanModel).showsForm) {
                    OwnDocumentFormView(scan: scanModel, persons: model.persons, labels: model.labels)
                }
        }
        .onChange(of: scanModel.phase) { _, phase in
            guard phase == .finished else { return }
            scanModel.reset()
            Task { await model.load() }
        }
    }

    @ViewBuilder private var content: some View {
        switch model.state {
        case .loading:
            Section {
                HStack(spacing: 12) {
                    ProgressView()
                    Text(DocumentStrings.loading)
                }
                .accessibilityElement(children: .combine)
            }
        case let .failed(message):
            Section {
                ErrorBanner(message, actionTitle: DocumentStrings.retry) { Task { await model.load() } }
            }
        case .loaded:
            if model.items.isEmpty {
                Section {
                    Text(model.emptyText).foregroundStyle(.secondary)
                    if !model.filter.isEmpty {
                        Button(DocumentStrings.archiveFiltersClear) { Task { await model.clearFilters() } }
                    }
                }
            } else {
                Section {
                    ForEach(model.items) { item in
                        if let documentID = item.row.documentID {
                            NavigationLink {
                                destination(documentID)
                            } label: {
                                ArchiveRowView(item: item)
                            }
                        }
                    }
                } header: {
                    Text(model.countLine)
                }
            }
        }
    }

    @ToolbarContentBuilder private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .primaryAction) {
            Button {
                model.showsFilters = true
            } label: {
                Label(DocumentStrings.archiveFilters, systemImage: filterSymbol)
            }
            .accessibilityValue(model.filter.isEmpty ? "" : "\(model.filter.count)")
        }
        if canAdd {
            ToolbarItem(placement: .primaryAction) {
                Menu {
                    if DocumentScannerView.isSupported {
                        Button {
                            Task { if await cameraList.prepareScanner() { showsScanner = true } }
                        } label: {
                            Label(DocumentStrings.scan, systemImage: "doc.viewfinder")
                        }
                    }
                    Button {
                        showsPhotoPicker = true
                    } label: {
                        Label(DocumentStrings.importPhotos, systemImage: "photo.on.rectangle")
                    }
                } label: {
                    Label(DocumentStrings.archiveAdd, systemImage: "plus")
                }
            }
        }
    }

    private var filterSymbol: String {
        let symbol = "line.3.horizontal.decrease.circle"
        return model.filter.isEmpty ? symbol : symbol + ".fill"
    }

    private func start(_ pages: [PageSource?]) {
        guard !pages.isEmpty else { return }
        scanModel.start(loaded: pages)
    }
}

/// One document of the archive: the post row, with "Eigen document" and "Geldig tot" or "Verlopen" in words.
struct ArchiveRowView: View {
    let item: ArchiveModel.Item

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            DocumentRowView(row: item.row)
            if item.isOwnDocument {
                AdaptiveLabel(DocumentStrings.archiveKindDocument, systemImage: "doc.text")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            if let expiry = item.expiry {
                AdaptiveLabel(expiry, systemImage: expirySymbol)
                    .font(.subheadline.weight(item.isExpired ? .semibold : .regular))
                    .foregroundStyle(item.isExpired ? BrievieColor.warning : .secondary)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(item.accessibilityLabel)
    }

    private var expirySymbol: String {
        if item.isExpired { return "exclamationmark.triangle.fill" }
        return "calendar"
    }
}

/// The archive's filters, each with the server's counts; "Wis filters" clears them all.
struct ArchiveFilterSheet: View {
    let model: ArchiveModel
    @State private var draft = ArchiveFilter()
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Picker(DocumentStrings.archiveFilterKind, selection: $draft.kind) {
                    Text(DocumentStrings.archiveFilterAny).tag(DocumentKind?.none)
                    ForEach(model.kindChoices, id: \.0) { kind, title in
                        Text(title).tag(DocumentKind?.some(kind))
                    }
                }
                Picker(DocumentStrings.archiveFilterType, selection: $draft.documentType) {
                    Text(DocumentStrings.archiveFilterAny).tag("")
                    ForEach(model.typeChoices, id: \.0) { code, title in
                        Text(title).tag(code)
                    }
                }
                Picker(DocumentStrings.archiveFilterPerson, selection: $draft.personID) {
                    Text(DocumentStrings.archiveFilterAny).tag(UUID?.none)
                    ForEach(model.personChoices, id: \.0) { id, name in
                        Text(name).tag(UUID?.some(id))
                    }
                }
                Picker(DocumentStrings.archiveFilterSender, selection: $draft.sender) {
                    Text(DocumentStrings.archiveFilterAny).tag("")
                    ForEach(model.senderChoices, id: \.0) { sender, title in
                        Text(title).tag(sender)
                    }
                }
                Picker(DocumentStrings.archiveFilterYear, selection: $draft.year) {
                    Text(DocumentStrings.archiveFilterAny).tag(Int?.none)
                    ForEach(model.yearChoices, id: \.0) { year, title in
                        Text(title).tag(Int?.some(year))
                    }
                }
                Picker(DocumentStrings.archiveFilterLabel, selection: $draft.labelID) {
                    Text(DocumentStrings.archiveFilterAny).tag(UUID?.none)
                    ForEach(model.labelChoices, id: \.0) { id, name in
                        Text(name).tag(UUID?.some(id))
                    }
                }
                Toggle(DocumentStrings.archiveFilterExpiring, isOn: $draft.expiring)
                Section {
                    Button(DocumentStrings.archiveFiltersClear) { draft = ArchiveFilter() }
                        .disabled(draft.isEmpty)
                }
            }
            .pickerStyle(.navigationLink)
            .navigationTitle(DocumentStrings.archiveFilters)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(DocumentStrings.archiveFiltersDone) {
                        let chosen = draft
                        dismiss()
                        Task { await model.apply(chosen) }
                    }
                }
            }
        }
        .onAppear { draft = model.filter }
    }
}

/// "Dit document bewaren": title, type, date, Van wie, labels, Geldig tot with its reminder, Bewaren tot and
/// "Alleen voor deze persoon". One button: "Bewaren".
struct OwnDocumentFormView: View {
    @Bindable var scan: ScanFlowModel
    let persons: [Person]
    let labels: [DocumentLabel]

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField(DocumentStrings.keepFieldTitle, text: $scan.form.title)
                    if !scan.form.canSave {
                        Text(DocumentStrings.keepTitleMissing)
                            .font(.footnote)
                            .foregroundStyle(BrievieColor.warning)
                    }
                    Picker(DocumentStrings.keepFieldType, selection: typeBinding) {
                        ForEach(DocumentTypes.ownDocumentTypes, id: \.code) { type in
                            Text(type.label).tag(type.code)
                        }
                    }
                    DatePicker(
                        DocumentStrings.keepFieldDate, selection: date(\.documentDate), displayedComponents: .date
                    )
                } header: {
                    Text(DocumentStrings.keepFieldTitle)
                }
                if !persons.isEmpty {
                    Section(DocumentStrings.keepFieldPersons) {
                        ForEach(persons.filter { !$0.isArchived }) { person in
                            Toggle(person.displayName, isOn: member(person.id, of: \.personIDs))
                        }
                    }
                }
                if !labels.isEmpty {
                    Section(DocumentStrings.keepFieldLabels) {
                        ForEach(labels) { label in
                            Toggle(label.name, isOn: member(label.id, of: \.labelIDs))
                        }
                    }
                }
                Section {
                    Toggle(DocumentStrings.keepFieldExpires, isOn: $scan.form.hasExpiry)
                    if scan.form.hasExpiry {
                        DatePicker(
                            DocumentStrings.keepFieldExpires, selection: date(\.expiresOn), displayedComponents: .date
                        )
                        Picker(DocumentStrings.keepFieldRemind, selection: $scan.form.remindDays) {
                            ForEach(OwnDocumentType.remindDayChoices, id: \.self) { days in
                                Text(String(format: DocumentStrings.keepRemindDays, days)).tag(days)
                            }
                        }
                    }
                    Toggle(DocumentStrings.keepFieldRetain, isOn: $scan.form.hasRetention)
                    if scan.form.hasRetention {
                        DatePicker(
                            DocumentStrings.keepFieldRetain, selection: date(\.retainUntil), displayedComponents: .date
                        )
                    }
                }
                Section {
                    Toggle(DocumentStrings.keepFieldPrivate, isOn: privateBinding)
                } footer: {
                    if scan.form.isPrivate { Text(DocumentStrings.keepPrivateNote) }
                }
            }
            .navigationTitle(DocumentStrings.keepTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(DocumentStrings.keepCancel) { scan.showsForm = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(DocumentStrings.keepSave) { Task { await scan.saveDocument() } }
                        .disabled(!scan.form.canSave)
                }
            }
        }
    }

    private var typeBinding: Binding<String> {
        Binding(get: { scan.form.documentType }, set: { scan.form.setType($0) })
    }

    private var privateBinding: Binding<Bool> {
        Binding(get: { scan.form.isPrivate }, set: { scan.form.setPrivate($0) })
    }

    private func date(_ path: WritableKeyPath<OwnDocumentForm, CalendarDate>) -> Binding<Date> {
        Binding(
            get: { scan.form[keyPath: path].date(in: .current) },
            set: { scan.form[keyPath: path] = CalendarDate($0, in: .current) }
        )
    }

    private func member(_ id: UUID, of path: WritableKeyPath<OwnDocumentForm, Set<UUID>>) -> Binding<Bool> {
        Binding(
            get: { scan.form[keyPath: path].contains(id) },
            set: { isOn in
                if isOn { scan.form[keyPath: path].insert(id) } else { scan.form[keyPath: path].remove(id) }
            }
        )
    }
}
#endif
