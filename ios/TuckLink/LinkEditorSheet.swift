import SwiftUI

struct LinkEditorSheet: View {
    @EnvironmentObject private var store: Store
    @Environment(\.dismiss) private var dismiss

    let link: LinkItem?
    let onSaved: (LinkItem) -> Void

    @State private var urlText: String
    @State private var titleText: String
    @State private var topicId: String
    @State private var errorMessage: String?
    @FocusState private var urlFocused: Bool

    init(link: LinkItem?, onSaved: @escaping (LinkItem) -> Void) {
        self.link = link
        self.onSaved = onSaved
        _urlText = State(initialValue: link?.url ?? "")
        _titleText = State(initialValue: link?.title ?? "")
        _topicId = State(initialValue: link?.topicId ?? "general")
    }

    private var isEditing: Bool { link != nil }

    private var cleanTitle: String {
        titleText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        NavigationView {
            Form {
                Section {
                    if isEditing {
                        HStack(spacing: 10) {
                            Image(systemName: "lock.fill")
                                .font(.system(size: 12))
                                .foregroundColor(Theme.secondaryLabel)
                            Text(urlText)
                                .font(.system(size: 14))
                                .foregroundColor(Theme.secondaryLabel)
                                .lineLimit(1)
                            Spacer()
                        }
                    } else {
                        TextField("https://ejemplo.com", text: $urlText)
                            .font(.system(size: 15))
                            .keyboardType(.URL)
                            .textInputAutocapitalization(.never)
                            .disableAutocorrection(true)
                            .focused($urlFocused)
                    }
                } header: {
                    Text("Enlace")
                } footer: {
                    if isEditing {
                        Text("La dirección no se puede cambiar. Crea un enlace nuevo si necesitas otra URL.")
                    } else {
                        Text("Si no escribes http:// o https://, se añadirá https:// automáticamente.")
                    }
                }

                Section {
                    TextField("Nombre del enlace", text: $titleText)
                        .font(.system(size: 15))
                        .textInputAutocapitalization(.sentences)
                        .onChange(of: titleText) { value in
                            if value.count > 80 {
                                titleText = String(value.prefix(80))
                            }
                        }
                } header: {
                    Text("Nombre")
                } footer: {
                    HStack {
                        Text("Si lo dejas vacío se usará el dominio.")
                        Spacer()
                        Text("\(titleText.count)/80")
                            .monospacedDigit()
                    }
                }

                Section {
                    ForEach(store.topics) { topic in
                        Button {
                            Haptic.tap()
                            topicId = topic.id
                        } label: {
                            HStack(spacing: 10) {
                                Text(topic.emoji)
                                Text(topic.name)
                                    .foregroundColor(Theme.label)
                                Spacer()
                                if topicId == topic.id {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundColor(Theme.blue)
                                }
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                } header: {
                    Text("Tema")
                }

                if let errorMessage = errorMessage {
                    Section {
                        Label(errorMessage, systemImage: "exclamationmark.triangle.fill")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(Theme.orange)
                    }
                }
            }
            .navigationTitle(isEditing ? "Editar enlace" : "Nuevo enlace")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar", action: save)
                        .font(.system(size: 17, weight: .semibold))
                        .disabled(!isEditing && urlText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .onAppear {
                if link == nil,
                   store.topics.contains(where: { $0.id == store.selectedTopicId }) {
                    topicId = store.selectedTopicId
                }
                if link == nil {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                        urlFocused = true
                    }
                }
            }
        }
        .navigationViewStyle(.stack)
    }

    private func save() {
        errorMessage = nil

        if let existing = link {
            guard store.topics.contains(where: { $0.id == topicId }) else {
                errorMessage = "Elige un tema válido."
                return
            }
            store.update(existing, title: titleText, topicId: topicId)
            guard let updated = store.links.first(where: { $0.id == existing.id }) else { return }
            onSaved(updated)
            dismiss()
            return
        }

        let normalized = URLHelpers.normalizeInput(urlText)
        guard URLHelpers.isWebURL(normalized) else {
            Haptic.warning()
            errorMessage = "Escribe una URL válida que empiece por http:// o https://."
            return
        }
        guard !store.isSaved(normalized) else {
            Haptic.warning()
            errorMessage = "Ese enlace ya está guardado."
            return
        }
        guard let saved = store.addLink(url: normalized, title: cleanTitle, topicId: topicId) else {
            errorMessage = "No se pudo guardar el enlace."
            return
        }
        onSaved(saved)
        dismiss()
    }
}
