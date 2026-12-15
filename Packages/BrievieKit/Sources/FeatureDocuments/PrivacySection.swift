#if os(iOS)
import BrievieCore
import BrievieUI
import SwiftUI

/// "Wie kan dit zien?": "Privé voor Anne en Bob" or that the letter follows "Wie ziet wat", with "Privé maken"
/// or "Niet meer privé" for a member when the server allows it. Each asks first, in the web's words.
struct PrivacySection: View {
    @Bindable var model: ConfirmedDocumentModel

    var body: some View {
        Section {
            if let error = model.privacyError {
                ErrorBanner(error)
            }
            if let line = model.privacyLine {
                AdaptiveLabel(line, systemImage: "lock.fill")
            } else {
                Text(DocumentStrings.privacyEveryone)
                    .foregroundStyle(.secondary)
            }
            if model.canMakePrivate {
                Button {
                    model.askPrivacy(.makePrivate)
                } label: {
                    AdaptiveLabel(DocumentStrings.privacyMakePrivate, systemImage: "lock")
                }
            }
            if model.canMakePublic {
                Button {
                    model.askPrivacy(.makePublic)
                } label: {
                    AdaptiveLabel(DocumentStrings.privacyMakePublic, systemImage: "lock.open")
                }
            }
        } header: {
            Text(DocumentStrings.privacyHeader)
        }
        .confirmationDialog(
            title, isPresented: isAsking, titleVisibility: .visible, presenting: model.privacyQuestion
        ) { question in
            Button(question == .makePrivate ? DocumentStrings.privacyMakePrivate : DocumentStrings.privacyMakePublic) {
                Task { await model.answerPrivacy(question) }
            }
            Button(DocumentStrings.privacyCancel, role: .cancel) { model.privacyQuestion = nil }
        } message: { question in
            Text(question == .makePrivate
                ? DocumentStrings.privacyMakePrivateMessage : DocumentStrings.privacyMakePublicMessage)
        }
    }

    private var title: String {
        model.privacyQuestion == .makePublic
            ? DocumentStrings.privacyMakePublicTitle : DocumentStrings.privacyMakePrivate
    }

    private var isAsking: Binding<Bool> {
        Binding(get: { model.privacyQuestion != nil }, set: { if !$0 { model.privacyQuestion = nil } })
    }
}
#endif
