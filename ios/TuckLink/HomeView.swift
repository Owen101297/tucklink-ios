import SwiftUI
import UIKit

struct HomeView: View {
    @EnvironmentObject private var store: Store
    @Binding var selectedTab: AppTab

    @State private var urlText = ""
    @State private var toast: ToastMessage?
    @State private var showEditor = false
    @FocusState private var urlFocused: Bool

    private var recent: [LinkItem] {
        Array(store.sortedLinks.prefix(4))
    }

    private var canSave: Bool {
        !urlText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var normalizedInput: String {
        URLHelpers.normalizeInput(urlText)
    }

    private var isDuplicate: Bool {
        canSave && URLHelpers.isWebURL(normalizedInput) && store.isSaved(normalizedInput)
    }

    private var weekCount: Int {
        let limit = Calendar.current.date(byAdding: .day, value: -7, to: Date()) ?? Date()
        return store.links.filter { $0.date >= limit }.count
    }

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 18) {
                    quickAddCard
                    statsCard
                    recentSection
                }
                .padding(.horizontal, 16)
                .padding(.top, 4)
                .padding(.bottom, 28)
            }
            .background(Theme.groupedBackground.ignoresSafeArea())
            .navigationTitle("Inicio")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        Haptic.tap()
                        selectedTab = .settings
                    } label: {
                        Image(systemName: "gearshape")
                            .font(.system(size: 16, weight: .semibold))
                    }
                    .accessibilityLabel("Ajustes")
                }
            }
            .overlay(ToastHost(message: $toast), alignment: .top)
            .sheet(isPresented: $showEditor) {
                LinkEditorSheet(link: nil) { saved in
                    toast = ToastMessage(text: "“\(saved.displayTitle)” guardado")
                    Haptic.success()
                }
                .environmentObject(store)
            }
        }
        .navigationViewStyle(.stack)
    }

    // MARK: - Tarjeta para guardar

    private var quickAddCard: some View {
        GroupedCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 10) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .fill(Theme.blue.opacity(0.12))
                            .frame(width: 34, height: 34)
                        Image(systemName: "link.badge.plus")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(Theme.blue)
                    }
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Guardar enlace")
                            .font(.system(size: 15, weight: .semibold))
                        Text("Pega una URL y elige un tema")
                            .font(.system(size: 12))
                            .foregroundColor(Theme.secondaryLabel)
                    }
                    Spacer()
                    Button {
                        Haptic.tap()
                        showEditor = true
                    } label: {
                        Image(systemName: "square.and.pencil")
                            .font(.system(size: 15, weight: .semibold))
                            .frame(width: 34, height: 34)
                            .background(Theme.fill)
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Añadir con detalles")
                }

                HStack(spacing: 8) {
                    TextField("https://…", text: $urlText)
                        .font(.system(size: 15))
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .disableAutocorrection(true)
                        .focused($urlFocused)
                        .submitLabel(.done)
                        .onSubmit(save)
                        .padding(.horizontal, 12)
                        .frame(height: 44)
                        .background(Theme.fill)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .accessibilityLabel("Dirección del enlace")

                    Button(action: save) {
                        Image(systemName: isDuplicate ? "checkmark" : "arrow.up")
                            .font(.system(size: 16, weight: .bold))
                            .frame(width: 44, height: 44)
                            .background(canSave ? Theme.blue : Theme.fill)
                            .foregroundColor(canSave ? .white : Theme.secondaryLabel)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .disabled(!canSave)
                    .accessibilityLabel("Guardar enlace")
                }

                if isDuplicate {
                    Label("Este enlace ya está guardado", systemImage: "checkmark.circle")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(Theme.green)
                }

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(store.topics) { topic in
                            TopicChip(topic: topic, selected: store.selectedTopicId == topic.id) {
                                Haptic.tap()
                                store.selectedTopicId = topic.id
                            }
                        }
                    }
                    .padding(.vertical, 1)
                }
            }
        }
    }

    // MARK: - Estadísticas

    private var statsCard: some View {
        GroupedCard(padding: 14) {
            HStack(spacing: 0) {
                stat(value: "\(store.links.count)", label: "Enlaces")
                statDivider
                stat(value: "\(store.topics.count)", label: "Temas")
                statDivider
                stat(value: "\(weekCount)", label: "Esta semana")
            }
        }
    }

    private func stat(value: String, label: String) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .foregroundColor(Theme.label)
            Text(label)
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(Theme.secondaryLabel)
        }
        .frame(maxWidth: .infinity)
    }

    private var statDivider: some View {
        Rectangle()
            .fill(Theme.separator.opacity(0.5))
            .frame(width: 1, height: 28)
    }

    // MARK: - Recientes

    private var recentSection: some View {
        VStack(spacing: 8) {
            HStack {
                Text("Recientes")
                    .font(.system(size: 17, weight: .bold))
                Spacer()
                if !store.links.isEmpty {
                    Button {
                        Haptic.tap()
                        selectedTab = .links
                    } label: {
                        Text("Ver todos")
                            .font(.system(size: 14, weight: .semibold))
                    }
                }
            }
            .padding(.horizontal, 4)

            GroupedCard(padding: 0) {
                if recent.isEmpty {
                    EmptyStateView(
                        symbol: "link",
                        title: "Sin enlaces todavía",
                        message: "Pega tu primer enlace arriba y quedará guardado en este iPhone."
                    )
                } else {
                    VStack(spacing: 0) {
                        ForEach(recent) { item in
                            Button {
                                open(item)
                            } label: {
                                LinkRow(item: item, topic: store.topic(for: item.topicId))
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 8)
                            }
                            .buttonStyle(.plain)
                            .contextMenu {
                                Button {
                                    UIPasteboard.general.string = item.url
                                    toast = ToastMessage(text: "Enlace copiado", symbol: "doc.on.doc.fill", tint: Theme.blue)
                                } label: {
                                    Label("Copiar enlace", systemImage: "doc.on.doc")
                                }
                            }

                            if item.id != recent.last?.id {
                                Divider().padding(.leading, 62)
                            }
                        }
                    }
                }
            }
        }
    }

    // MARK: - Acciones

    private func save() {
        guard canSave else { return }
        let normalized = URLHelpers.normalizeInput(urlText)

        guard URLHelpers.isWebURL(normalized) else {
            Haptic.warning()
            toast = ToastMessage(text: "Enlace no válido", symbol: "exclamationmark.triangle.fill", tint: Theme.orange)
            return
        }

        if store.isSaved(normalized) {
            Haptic.warning()
            toast = ToastMessage(text: "Este enlace ya está guardado", symbol: "checkmark.circle.fill")
            return
        }

        guard let saved = store.addLink(url: normalized) else { return }
        Haptic.success()
        urlText = ""
        urlFocused = false
        toast = ToastMessage(text: "“\(saved.displayTitle)” guardado")
    }

    private func open(_ item: LinkItem) {
        Haptic.tap()
        guard item.isSafeURL, let url = URL(string: item.url) else {
            toast = ToastMessage(text: "Enlace no válido", symbol: "exclamationmark.triangle.fill", tint: Theme.orange)
            return
        }
        UIApplication.shared.open(url)
    }
}
