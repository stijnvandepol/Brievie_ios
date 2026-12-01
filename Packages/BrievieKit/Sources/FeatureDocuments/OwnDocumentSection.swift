#if os(iOS)
import BrievieCore
import BrievieUI
import SwiftUI

/// An own document's facts: title, type, date, "Geldig tot" with its reminder, "Bewaren tot", and "Wijzigen"
/// for a member. No letter status, sender or review.
struct OwnDocumentSection: View {
    @Bindable var model: ConfirmedDocumentModel

    var body: some View {
        let summary = model.detail.summary
        Section {
            LabeledContent(DocumentStrings.detailTitle, value: summary.archive.title)
            LabeledContent(DocumentStrings.keepFieldType, value: DocumentTypes.documentTypeLabel(summary.documentType))
            if let date = summary.letterDate {
                LabeledContent(DocumentStrings.keepFieldDate, value: date.display)
            }
            if let expiry = model.expiryLine() {
                AdaptiveLabel(expiry, systemImage: "calendar")
                Text(String(format: DocumentStrings.keepRemindDays, summary.archive.remindDays))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            if let retention = model.retentionLine {
                AdaptiveLabel(retention, systemImage: "lock.doc")
            }
            if model.canEditDetails {
                Button(DocumentStrings.detailEdit) { model.startEditingDetails() }
            }
        } header: {
            Text(DocumentStrings.archiveKindDocument)
        }
        .sheet(isPresented: isEditing) {
            DetailsSheet(model: model)
        }
    }

    private var isEditing: Binding<Bool> {
        Binding(get: { model.detailsDraft != nil }, set: { if !$0 { model.detailsDraft = nil } })
    }
}

private struct DetailsSheet: View {
    @Bindable var model: ConfirmedDocumentModel

    var body: some View {
        NavigationStack {
            Form {
                if let error = model.detailsError {
                    Section { ErrorBanner(error) }
                }
                if model.detailsDraft != nil {
                    fields
                }
            }
            .navigationTitle(DocumentStrings.detailEdit)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(DocumentStrings.keepCancel) { model.detailsDraft = nil }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(DocumentStrings.keepSave) { Task { await model.saveDetails() } }
                        .disabled(model.detailsDraft?.canSave != true)
                }
            }
        }
    }

    @ViewBuilder private var fields: some View {
        Section {
            TextField(DocumentStrings.keepFieldTitle, text: text(\.title))
            Picker(DocumentStrings.keepFieldType, selection: text(\.documentType)) {
                ForEach(DocumentTypes.ownDocumentTypes, id: \.code) { type in
                    Text(type.label).tag(type.code)
                }
            }
            DatePicker(DocumentStrings.keepFieldDate, selection: date(\.documentDate), displayedComponents: .date)
        }
        Section {
            Toggle(DocumentStrings.keepFieldExpires, isOn: flag(\.hasExpiry))
            if model.detailsDraft?.hasExpiry == true {
                DatePicker(DocumentStrings.keepFieldExpires, selection: date(\.expiresOn), displayedComponents: .date)
                Picker(DocumentStrings.keepFieldRemind, selection: days) {
                    ForEach(OwnDocumentType.remindDayChoices, id: \.self) { count in
                        Text(String(format: DocumentStrings.keepRemindDays, count)).tag(count)
                    }
                }
            }
            Toggle(DocumentStrings.keepFieldRetain, isOn: flag(\.hasRetention))
            if model.detailsDraft?.hasRetention == true {
                DatePicker(DocumentStrings.keepFieldRetain, selection: date(\.retainUntil), displayedComponents: .date)
            }
        }
    }

    private typealias Draft = ConfirmedDocumentModel.DetailsDraft

    private func text(_ path: WritableKeyPath<Draft, String>) -> Binding<String> {
        Binding(get: { model.detailsDraft?[keyPath: path] ?? "" }, set: { model.detailsDraft?[keyPath: path] = $0 })
    }

    private func flag(_ path: WritableKeyPath<Draft, Bool>) -> Binding<Bool> {
        Binding(
            get: { model.detailsDraft?[keyPath: path] ?? false }, set: { model.detailsDraft?[keyPath: path] = $0 }
        )
    }

    private var days: Binding<Int> {
        Binding(get: { model.detailsDraft?.remindDays ?? 30 }, set: { model.detailsDraft?.remindDays = $0 })
    }

    private func date(_ path: WritableKeyPath<Draft, CalendarDate>) -> Binding<Date> {
        Binding(
            get: { (model.detailsDraft?[keyPath: path] ?? CalendarDate(Date(), in: .current)).date(in: .current) },
            set: { model.detailsDraft?[keyPath: path] = CalendarDate($0, in: .current) }
        )
    }
}
#endif
