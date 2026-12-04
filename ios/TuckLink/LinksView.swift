import SwiftUI
import UIKit

struct LinksView: View {
    @EnvironmentObject private var store: Store

    @State private var query = ""
    @State private var filterTopicId: String?
    @State private var editingLink: LinkItem?
    @State private var showCreate = false
    @State private var toast: ToastMessage?

    private var filtered: [LinkItem] {
        let base = store.links(in: filterTopicId)
        let clean = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !clean.isEmpty else { return base }
        return base.filter { item in
            item.displayTitle.lowercased().contains(clean)
                || item.url.lowercased().contains(clean)
                || item.domain.lowercased().contains(clean)
                || store.topicName(for: item.topicId).lowercased().contains(clean)
        }
    }

    private var groups: [LinkDayGroup] {
        store.grouped(filtered)
    }

    private var isFiltering: Bool {
        !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || filterTopicId != nil
    }

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                topicFilterBar
                content
            }
            .background(Theme.groupedBackground.ignoresSafeArea())
            .navigationTitle("Enlaces")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        Haptic.tap()
                        showCreate = true
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 16, weight: .semibold))
                    }
                    .accessibilityLabel("Nuevo enlace")
                }
            }
            .searchable(
                text: $query,
                placement: .navigationBarDrawer(displayMode: .always),
                prompt: "Buscar por nombre, URL o tema"
            )
            .overlay(ToastHost(message: $toast), alignment: .top)
            .sheet(item: $editingLink) { item in
                LinkEditorSheet(link: item) { saved in
                    toast = ToastMessage(text: "“\(saved.displayTitle)” actualizado")
                    Haptic.success()
                }
                .environmentObject(store)
            }
            .sheet(isPresented: $showCreate) {
                LinkEditorSheet(link: nil) { saved in
                    toast = ToastMessage(text: "“\(saved.displayTitle)” guardado")
                    Haptic.success()
                }
                .environmentObject(store)
            }
        }
        .navigationViewStyle(.stack)
    }

    // MARK: - Filtro por tema

    private var topicFilterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                filterChip(title: "Todos", emoji: "🗂️", selected: filterTopicId == nil) {
                    filterTopicId = nil
                }
                ForEach(store.topics) { topic in
                    filterChip(title: topic.name, emoji: topic.emoji, selected: filterTopicId == topic.id) {
                        filterTopicId = topic.id
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
        }
        .background(Theme.groupedBackground)
    }

    private func filterChip(title: String, emoji: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button {
            Haptic.tap()
            withAnimation(.easeOut(duration: 0.15)) { action() }
        } label: {
            HStack(spacing: 5) {
                Text(emoji).font(.system(size: 13))
                Text(title).font(.system(size: 13, weight: .medium))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(selected ? Theme.blue : Theme.card)
            .foregroundColor(selected ? .white : Theme.label)
            .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    // MARK: - Contenido

    @ViewBuilder
    private var content: some View {
        if store.links.isEmpty {
            ScrollView {
                EmptyStateView(
                    symbol: "link",
                    title: "Aún no hay enlaces",
                    message: "Guarda tu primer enlace desde Inicio o con el botón + de arriba."
                )
                .padding(.top, 48)
                Button {
                    Haptic.tap()
                    showCreate = true
                } label: {
                    Text("Añadir enlace")
                        .font(.system(size: 15, weight: .semibold))
                        .padding(.horizontal, 18)
                        .padding(.vertical, 11)
                        .background(Theme.blue)
                        .foregroundColor(.white)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        } else if filtered.isEmpty {
            ScrollView {
                EmptyStateView(
                    symbol: "magnifyingglass",
                    title: isFiltering ? "Sin resultados" : "Sin enlaces",
                    message: isFiltering
                        ? "Prueba con otro término o quita el filtro de tema."
                        : "Este tema todavía no tiene enlaces."
                )
                .padding(.top, 40)
                if isFiltering {
                    Button {
                        withAnimation(.easeOut(duration: 0.2)) {
                            query = ""
                            filterTopicId = nil
                        }
                    } label: {
                        Text("Quitar filtros")
                            .font(.system(size: 15, weight: .semibold))
                            .padding(.horizontal, 18)
                            .padding(.vertical, 11)
                            .background(Theme.fill)
                            .foregroundColor(Theme.label)
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
        } else {
            List {
                ForEach(groups) { group in
                    Section(
                        header: Text(DateFormatting.header(for: group.date))
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(Theme.secondaryLabel)
                            .textCase(nil)
                    ) {
                        ForEach(group.items) { item in
                            Button {
                                open(item)
                            } label: {
                                LinkRow(item: item, topic: store.topic(for: item.topicId))
                            }
                            .buttonStyle(.plain)
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button(role: .destructive) {
                                    delete(item)
                                } label: {
                                    Label("Eliminar", systemImage: "trash")
                                }
                            }
                            .swipeActions(edge: .leading) {
                                Button {
                                    Haptic.tap()
                                    editingLink = item
                                } label: {
                                    Label("Editar", systemImage: "pencil")
                                }
                                .tint(Theme.blue)
                            }
                            .contextMenu {
                                Button {
                                    open(item)
                                } label: {
                                    Label("Abrir en Safari", systemImage: "safari")
                                }
                                Button {
                                    editingLink = item
                                } label: {
                                    Label("Editar", systemImage: "pencil")
                                }
                                Button {
                                    UIPasteboard.general.string = item.url
                                    toast = ToastMessage(text: "Enlace copiado", symbol: "doc.on.doc.fill", tint: Theme.blue)
                                    Haptic.tap()
                                } label: {
                                    Label("Copiar enlace", systemImage: "doc.on.doc")
                                }
                                Divider()
                                Button(role: .destructive) {
                                    delete(item)
                                } label: {
                                    Label("Eliminar", systemImage: "trash")
                                }
                            }
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
        }
    }

    // MARK: - Acciones

    private func open(_ item: LinkItem) {
        Haptic.tap()
        guard item.isSafeURL, let url = URL(string: item.url) else {
            toast = ToastMessage(text: "Enlace no válido", symbol: "exclamationmark.triangle.fill", tint: Theme.orange)
            return
        }
        UIApplication.shared.open(url)
    }

    private func delete(_ item: LinkItem) {
        Haptic.warning()
        withAnimation(.easeOut(duration: 0.2)) {
            store.delete(item)
        }
        toast = ToastMessage(text: "Enlace eliminado", symbol: "trash.fill", tint: Theme.red)
    }
}
