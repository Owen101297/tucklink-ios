import Foundation

// MARK: - Tema

struct Topic: Identifiable, Codable, Hashable {
    let id: String
    var name: String
    var emoji: String

    static let defaults: [Topic] = [
        Topic(id: "general", name: "General", emoji: "📌"),
        Topic(id: "trabajo", name: "Trabajo", emoji: "💼"),
        Topic(id: "ideas", name: "Ideas", emoji: "💡"),
        Topic(id: "aprender", name: "Aprender", emoji: "📚"),
        Topic(id: "videos", name: "Videos", emoji: "🎬"),
        Topic(id: "compras", name: "Compras", emoji: "🛍️")
    ]
}

// MARK: - Enlace

struct LinkItem: Identifiable, Codable, Hashable {
    let id: String
    var url: String
    var title: String
    var topicId: String
    var createdAt: String

    init(id: String = "link_\(Int(Date().timeIntervalSince1970 * 1000))",
         url: String,
         title: String,
         topicId: String,
         createdAt: String = DateParsing.string(from: Date())) {
        self.id = id
        self.url = url
        self.title = title
        self.topicId = topicId
        self.createdAt = createdAt
    }

    // Tolerante con respaldos antiguos o incompletos.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let rawURL = try container.decodeIfPresent(String.self, forKey: .url) ?? ""
        let rawTitle = try container.decodeIfPresent(String.self, forKey: .title) ?? ""
        id = try container.decodeIfPresent(String.self, forKey: .id)
            ?? "link_\(Int(Date().timeIntervalSince1970 * 1000))_\(Int.random(in: 100...999))"
        url = rawURL
        title = rawTitle
        topicId = try container.decodeIfPresent(String.self, forKey: .topicId) ?? "general"
        createdAt = try container.decodeIfPresent(String.self, forKey: .createdAt)
            ?? DateParsing.string(from: Date())
    }

    var date: Date { DateParsing.date(from: createdAt) ?? .distantPast }
    var domain: String { URLHelpers.domain(from: url) }
    var displayTitle: String {
        let clean = title.trimmingCharacters(in: .whitespacesAndNewlines)
        return clean.isEmpty ? domain : clean
    }
    var isSafeURL: Bool { URLHelpers.isWebURL(url) }
}

// MARK: - Respaldo (mismo contrato que la PWA)

struct BackupFile: Codable {
    var app: String?
    var exportedAt: String?
    var topics: [Topic]?
    var links: [LinkItem]
}

// MARK: - Grupo por día

struct LinkDayGroup: Identifiable {
    let date: Date
    let items: [LinkItem]

    var id: Date { date }
}

// MARK: - Fechas ISO 8601

enum DateParsing {
    private static let withFraction: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter
    }()

    private static let plain: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        return formatter
    }()

    static func date(from string: String) -> Date? {
        withFraction.date(from: string) ?? plain.date(from: string)
    }

    static func string(from date: Date) -> String {
        withFraction.string(from: date)
    }
}

// MARK: - Utilidades de URL

enum URLHelpers {
    static func normalizeInput(_ raw: String) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return "" }
        if trimmed.range(of: "^[a-zA-Z][a-zA-Z0-9+.-]*://", options: .regularExpression) != nil {
            return trimmed
        }
        return "https://" + trimmed
    }

    static func isWebURL(_ string: String) -> Bool {
        guard let components = URLComponents(string: string),
              let scheme = components.scheme?.lowercased(),
              scheme == "http" || scheme == "https",
              let host = components.host,
              !host.isEmpty else { return false }
        return true
    }

    static func domain(from url: String) -> String {
        guard let host = URLComponents(string: url)?.host, !host.isEmpty else {
            return url
        }
        return host.hasPrefix("www.") ? String(host.dropFirst(4)) : host
    }

    static func normalizedForCompare(_ url: String) -> String {
        guard let components = URLComponents(string: url),
              let host = components.host else {
            return url.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        }
        let path = components.path.hasSuffix("/") ? String(components.path.dropLast()) : components.path
        return (host.hasPrefix("www.") ? String(host.dropFirst(4)) : host).lowercased()
            + path.lowercased()
            + (components.query ?? "").lowercased()
    }

    static func faviconURL(for url: String, size: Int = 128) -> URL? {
        let host = domain(from: url)
        guard !host.isEmpty, host != url else { return nil }
        var components = URLComponents(string: "https://www.google.com/s2/favicons")
        components?.queryItems = [
            URLQueryItem(name: "domain", value: host),
            URLQueryItem(name: "sz", value: String(size))
        ]
        return components?.url
    }
}

// MARK: - Texto de fechas en español

enum DateFormatting {
    static let locale = Locale(identifier: "es_CO")

    static func header(for date: Date, now: Date = Date()) -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(date) { return "Hoy" }
        if calendar.isDateInYesterday(date) { return "Ayer" }

        let formatter = DateFormatter()
        formatter.locale = locale
        let sameYear = calendar.component(.year, from: date) == calendar.component(.year, from: now)
        formatter.dateFormat = sameYear ? "EEEE d 'de' MMMM" : "EEEE d 'de' MMMM 'de' yyyy"
        let text = formatter.string(from: date)
        return text.prefix(1).uppercased() + String(text.dropFirst())
    }

    static func relative(for date: Date, now: Date = Date()) -> String {
        let seconds = max(0, now.timeIntervalSince(date))
        if seconds < 60 { return "Ahora" }
        if seconds < 3600 { return "Hace \(Int(seconds / 60)) min" }
        if seconds < 86400 { return "Hace \(Int(seconds / 3600)) h" }
        if seconds < 604800 { return "Hace \(Int(seconds / 86400)) d" }
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.dateFormat = "d MMM"
        return formatter.string(from: date)
    }
}
