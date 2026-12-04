import Foundation
import Combine

@MainActor
final class Store: ObservableObject {
    @Published private(set) var links: [LinkItem] = []
    @Published private(set) var topics: [Topic] = Topic.defaults
    @Published var selectedTopicId: String = "general"

    private struct Snapshot: Codable {
        var links: [LinkItem]
        var topics: [Topic]
    }

    private let fileManager = FileManager.default

    private var directory: URL {
        let support = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? fileManager.temporaryDirectory
        return support.appendingPathComponent("TuckLink", isDirectory: true)
    }

    private var stateURL: URL {
        directory.appendingPathComponent("state.json")
    }

    init() {
        load()
    }

    // MARK: - Persistencia

    private func load() {
        guard let data = try? Data(contentsOf: stateURL),
              let snapshot = try? JSONDecoder().decode(Snapshot.self, from: data) else {
            topics = Topic.defaults
            links = []
            return
        }
        topics = snapshot.topics.isEmpty ? Topic.defaults : snapshot.topics
        links = snapshot.links
        if !topics.contains(where: { $0.id == selectedTopicId }) {
            selectedTopicId = topics.first?.id ?? "general"
        }
    }

    private func persist() {
        do {
            try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            let data = try encoder.encode(Snapshot(links: links, topics: topics))
            try data.write(to: stateURL, options: .atomic)
        } catch {
            NSLog("TuckLink: no se pudo guardar el estado: %@", error.localizedDescription)
        }
    }

    // MARK: - Consultas

    var sortedLinks: [LinkItem] {
        links.sorted { $0.date > $1.date }
    }

    var linkCount: Int { links.count }

    func topic(for id: String) -> Topic? {
        topics.first { $0.id == id }
    }

    func topicName(for id: String) -> String {
        topic(for: id)?.name ?? "Sin tema"
    }

    func links(in topicId: String?) -> [LinkItem] {
        guard let topicId = topicId else { return sortedLinks }
        return sortedLinks.filter { $0.topicId == topicId }
    }

    func isSaved(_ rawURL: String) -> Bool {
        let key = URLHelpers.normalizedForCompare(rawURL)
        return links.contains { URLHelpers.normalizedForCompare($0.url) == key }
    }

    func grouped(_ items: [LinkItem]) -> [LinkDayGroup] {
        let calendar = Calendar.current
        let groups = Dictionary(grouping: items) { calendar.startOfDay(for: $0.date) }
        return groups.keys.sorted(by: >).map { key in
            LinkDayGroup(date: key, items: (groups[key] ?? []).sorted { $0.date > $1.date })
        }
    }

    // MARK: - Enlaces

    @discardableResult
    func addLink(url rawURL: String, title: String = "", topicId: String? = nil) -> LinkItem? {
        let normalized = URLHelpers.normalizeInput(rawURL)
        guard URLHelpers.isWebURL(normalized) else { return nil }

        let resolvedTopic = topicId ?? selectedTopicId
        let safeTopic = topics.contains(where: { $0.id == resolvedTopic })
            ? resolvedTopic
            : (topics.first?.id ?? "general")
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let item = LinkItem(
            url: normalized,
            title: cleanTitle.isEmpty ? URLHelpers.domain(from: normalized) : String(cleanTitle.prefix(80)),
            topicId: safeTopic
        )
        links.insert(item, at: 0)
        persist()
        return item
    }

    func update(_ item: LinkItem, title: String, topicId: String) {
        guard let index = links.firstIndex(where: { $0.id == item.id }) else { return }
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        links[index].title = cleanTitle.isEmpty
            ? URLHelpers.domain(from: links[index].url)
            : String(cleanTitle.prefix(80))
        if topics.contains(where: { $0.id == topicId }) {
            links[index].topicId = topicId
        }
        persist()
    }

    func delete(_ item: LinkItem) {
        links.removeAll { $0.id == item.id }
        persist()
    }

    func delete(_ items: [LinkItem]) {
        let ids = Set(items.map { $0.id })
        links.removeAll { ids.contains($0.id) }
        persist()
    }

    // MARK: - Temas

    @discardableResult
    func addTopic(name rawName: String, emoji: String) -> Topic? {
        let clean = rawName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return nil }

        let duplicate = topics.contains {
            $0.name.compare(clean, options: .caseInsensitive) == .orderedSame
        }
        guard !duplicate else { return nil }

        let slug = clean
            .folding(options: .diacriticInsensitive, locale: .current)
            .lowercased()
            .replacingOccurrences(of: "[^a-z0-9]+", with: "-", options: .regularExpression)
            .trimmingCharacters(in: CharacterSet(charactersIn: "-"))
        let base = slug.isEmpty ? "tema" : slug
        var identifier = base
        var counter = 2
        while topics.contains(where: { $0.id == identifier }) {
            identifier = "\(base)-\(counter)"
            counter += 1
        }

        let topic = Topic(
            id: identifier,
            name: String(clean.prefix(24)),
            emoji: emoji.isEmpty ? "🏷️" : String(emoji.prefix(2))
        )
        topics.append(topic)
        persist()
        return topic
    }

    // MARK: - Respaldo

    func backupData() throws -> Data {
        let backup = BackupFile(
            app: "Links",
            exportedAt: DateParsing.string(from: Date()),
            topics: topics,
            links: links
        )
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .withoutEscapingSlashes, .sortedKeys]
        return try encoder.encode(backup)
    }

    @discardableResult
    func importBackup(data: Data) throws -> Int {
        let backup = try JSONDecoder().decode(BackupFile.self, from: data)
        if let incomingTopics = backup.topics, !incomingTopics.isEmpty {
            topics = incomingTopics
        }
        links = backup.links
        if !topics.contains(where: { $0.id == selectedTopicId }) {
            selectedTopicId = topics.first?.id ?? "general"
        }
        persist()
        return links.count
    }

    func clearAllLinks() {
        links = []
        persist()
    }
}
