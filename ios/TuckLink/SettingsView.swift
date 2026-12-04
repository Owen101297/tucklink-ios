import SwiftUI
import UniformTypeIdentifiers

struct SettingsView: View {
    @EnvironmentObject private var store: Store

    @State private var toast: ToastMessage?
    @State private var shareItem: ShareItem?
    @State private var showImporter = false
    @State private var showAddTopic = false
    @State private var showDeleteConfirm = false

    private var version: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    }

    var body: some View {
        NavigationView {
            Form {
                Section {
                    HStack {
                        Label("Enlaces", systemImage: "link")
                        Spacer()
                        Text("\(store.links.count)")
                            .foregroundColor(Theme.secondaryLabel)
                            .monospacedDigit()
                    }
                    HStack {
                        Label("Temas", systemImage: "tag")
                        Spacer()
                        Text("\(store.topics.count)")
                            .foregroundColor(Theme.secondaryLabel)
                            .monospacedDigit()
                    }
                    if let latest = store.sortedLinks.first {
                        HStack {
                            Label("Último guardado", systemImage: "clock")
                            Spacer()
                            Text(DateFormatting.relative(for: latest.date))
                                .foregroundColor(Theme.secondaryLabel)
                        }
                    }
                } header: {
                    Text("Resumen")
                }

                Section {
                    Button {
                        exportBackup()
                    } label: {
                        Label("Exportar respaldo", systemImage: "square.and.arrow.up")
                    }

                    Button {
                        showImporter = true
                    } label: {
                        Label("Importar respaldo", systemImage: "square.and.arrow.down")
                    }
                } header: {
                    Text("Respaldo")
                } footer: {
                    Text("El respaldo es un archivo JSON compatible con la versión web de TuckLink. Al importar, los enlaces actuales se reemplazan por los del archivo.")
                }

                Section {
                    ForEach(store.topics) { topic in
                        HStack(spacing: 10) {
                            Text(topic.emoji)
                            Text(topic.name)
                            Spacer()
                            Text("\(store.links.filter { $0.topicId == topic.id }.count)")
                                .font(.system(size: 14))
                                .foregroundColor(Theme.secondaryLabel)
                                .monospacedDigit()
                        }
                    }

                    Button {
                        Haptic.tap()
                        showAddTopic = true
                    } label: {
                        Label("Nuevo tema", systemImage: "plus.circle.fill")
                    }
                } header: {
                    Text("Temas")
                } footer: {
                    Text("Los temas organizan tus enlaces. Puedes crear los que necesites.")
                }

                Section {
                    HStack {
                        Text("Versión")
                        Spacer()
                        Text(version)
                            .foregroundColor(Theme.secondaryLabel)
                    }
                    HStack {
                        Text("Datos")
                        Spacer()
                        Text("Solo en este iPhone")
                            .foregroundColor(Theme.secondaryLabel)
                    }
                } header: {
                    Text("Acerca de")
                } footer: {
                    Text("TuckLink es una app nativa en SwiftUI. No tiene cuentas, anuncios ni servidores: todo se guarda localmente.")
                }

                Section {
                    Button(role: .destructive) {
                        Haptic.warning()
                        showDeleteConfirm = true
                    } label: {
                        Label("Borrar todos los enlaces", systemImage: "trash")
                    }
                } footer: {
                    Text("Se eliminan todos los enlaces guardados. Los temas se conservan.")
                }
            }
            .navigationTitle("Ajustes")
            .navigationBarTitleDisplayMode(.large)
            .overlay(ToastHost(message: $toast), alignment: .top)
            .sheet(item: $shareItem) { item in
                ShareSheet(items: [item.url])
            }
            .sheet(isPresented: $showAddTopic) {
                AddTopicSheet { topic in
                    toast = ToastMessage(text: "Tema “\(topic.name)” creado", symbol: "tag.fill", tint: Theme.blue)
                    Haptic.success()
                }
                .environmentObject(store)
            }
            .fileImporter(
                isPresented: $showImporter,
                allowedContentTypes: [.json],
                allowsMultipleSelection: false
            ) { result in
                handleImport(result)
            }
            .alert("¿Borrar todos los enlaces?", isPresented: $showDeleteConfirm) {
                Button("Cancelar", role: .cancel) {}
                Button("Borrar todo", role: .destructive) {
                    withAnimation(.easeOut(duration: 0.2)) {
                        store.clearAllLinks()
                    }
                    Haptic.success()
                    toast = ToastMessage(text: "Enlaces eliminados", symbol: "trash.fill", tint: Theme.red)
                }
            } message: {
                Text("Esta acción no se puede deshacer. Los temas se conservan.")
            }
        }
        .navigationViewStyle(.stack)
    }

    // MARK: - Respaldo

    private func exportBackup() {
        do {
            let data = try store.backupData()
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "en_US_POSIX")
            formatter.dateFormat = "yyyy-MM-dd"
            let name = "links-respaldo-\(formatter.string(from: Date())).json"
            let url = FileManager.default.temporaryDirectory.appendingPathComponent(name)
            try data.write(to: url, options: .atomic)
            shareItem = ShareItem(url: url)
            Haptic.success()
        } catch {
            Haptic.warning()
            toast = ToastMessage(text: "No se pudo exportar", symbol: "xmark.octagon.fill", tint: Theme.red)
        }
    }

    private func handleImport(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard let url = urls.first else { return }
            let accessed = url.startAccessingSecurityScopedResource()
            defer { if accessed { url.stopAccessingSecurityScopedResource() } }
            do {
                let data = try Data(contentsOf: url)
                let count = try store.importBackup(data: data)
                Haptic.success()
                toast = ToastMessage(text: "Respaldo importado: \(count) enlaces")
            } catch {
                Haptic.warning()
                toast = ToastMessage(text: "Archivo inválido", symbol: "xmark.octagon.fill", tint: Theme.red)
            }
        case .failure:
            break
        }
    }
}

private struct ShareItem: Identifiable {
    let id = UUID()
    let url: URL
}

// MARK: - Crear tema

struct AddTopicSheet: View {
    @EnvironmentObject private var store: Store
    @Environment(\.dismiss) private var dismiss

    let onSaved: (Topic) -> Void

    @State private var name = ""
    @State private var emoji = "🏷️"
    @State private var errorMessage: String?

    private let emojis = [
        "🏷️", "📌", "💼", "💡", "📚", "🎬", "🛍️", "🎨",
        "🎵", "⚽️", "🍎", "✈️", "🏠", "💰", "🔧", "❤️"
    ]

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: 8)

    var body: some View {
        NavigationView {
            Form {
                Section {
                    TextField("Nombre del tema", text: $name)
                        .font(.system(size: 15))
                        .textInputAutocapitalization(.sentences)
                        .onChange(of: name) { value in
                            if value.count > 24 {
                                name = String(value.prefix(24))
                            }
                        }
                } header: {
                    Text("Nombre")
                } footer: {
                    HStack {
                        Text("Máximo 24 caracteres.")
                        Spacer()
                        Text("\(name.count)/24").monospacedDigit()
                    }
                }

                Section {
                    LazyVGrid(columns: columns, spacing: 10) {
                        ForEach(emojis, id: \.self) { option in
                            Button {
                                Haptic.tap()
                                emoji = option
                            } label: {
                                Text(option)
                                    .font(.system(size: 22))
                                    .frame(width: 34, height: 34)
                                    .background(emoji == option ? Theme.blue.opacity(0.18) : Color.clear)
                                    .clipShape(Circle())
                                    .overlay(
                                        Circle()
                                            .stroke(emoji == option ? Theme.blue : Color.clear, lineWidth: 1.5)
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 4)
                } header: {
                    Text("Icono")
                }

                if let errorMessage = errorMessage {
                    Section {
                        Label(errorMessage, systemImage: "exclamationmark.triangle.fill")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(Theme.orange)
                    }
                }
            }
            .navigationTitle("Nuevo tema")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Crear", action: create)
                        .font(.system(size: 17, weight: .semibold))
                        .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
        .navigationViewStyle(.stack)
    }

    private func create() {
        errorMessage = nil
        guard let topic = store.addTopic(name: name, emoji: emoji) else {
            Haptic.warning()
            errorMessage = "Escribe un nombre distinto a los temas existentes."
            return
        }
        onSaved(topic)
        dismiss()
    }
}
