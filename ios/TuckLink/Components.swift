import SwiftUI
import UIKit

// MARK: - Tarjeta agrupada estilo iOS

struct GroupedCard<Content: View>: View {
    var padding: CGFloat
    var content: Content

    init(padding: CGFloat = 16, @ViewBuilder content: () -> Content) {
        self.padding = padding
        self.content = content()
    }

    var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.card)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

// MARK: - Chip de tema

struct TopicChip: View {
    let topic: Topic
    var selected: Bool
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Text(topic.emoji).font(.system(size: 13))
                Text(topic.name).font(.system(size: 13, weight: .medium))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(selected ? Theme.blue : Theme.fill)
            .foregroundColor(selected ? .white : Theme.label)
            .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Icono del sitio

struct FaviconTile: View {
    let item: LinkItem
    var size: CGFloat = 36

    var body: some View {
        ZStack {
            if let url = URLHelpers.faviconURL(for: item.url) {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .success(let image):
                        image.resizable().scaledToFit().padding(size * 0.16)
                    default:
                        monogram
                    }
                }
            } else {
                monogram
            }
        }
        .frame(width: size, height: size)
        .background(Theme.fill)
        .clipShape(RoundedRectangle(cornerRadius: size * 0.28, style: .continuous))
    }

    private var monogram: some View {
        Text(String(item.domain.prefix(1)).uppercased())
            .font(.system(size: size * 0.42, weight: .semibold, design: .rounded))
            .foregroundColor(Theme.blue)
    }
}

// MARK: - Fila de enlace

struct LinkRow: View {
    let item: LinkItem
    let topic: Topic?
    var showTopic: Bool = true

    var body: some View {
        HStack(spacing: 12) {
            FaviconTile(item: item)
            VStack(alignment: .leading, spacing: 2) {
                Text(item.displayTitle)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(Theme.label)
                    .lineLimit(1)
                HStack(spacing: 4) {
                    Text(item.domain).lineLimit(1)
                    if let topic = topic, showTopic {
                        Text("·")
                        Text("\(topic.emoji) \(topic.name)").lineLimit(1)
                    }
                }
                .font(.system(size: 12))
                .foregroundColor(Theme.secondaryLabel)
            }
            Spacer(minLength: 4)
            Image(systemName: "chevron.right")
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(Theme.tertiaryLabel)
        }
        .padding(.vertical, 3)
        .contentShape(Rectangle())
    }
}

// MARK: - Vacío

struct EmptyStateView: View {
    let symbol: String
    let title: String
    let message: String

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: symbol)
                .font(.system(size: 38, weight: .light))
                .foregroundColor(Theme.secondaryLabel)
            Text(title)
                .font(.system(size: 17, weight: .semibold))
            Text(message)
                .font(.system(size: 14))
                .foregroundColor(Theme.secondaryLabel)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
        .padding(.horizontal, 24)
    }
}

// MARK: - Toast flotante

struct ToastMessage: Identifiable, Equatable {
    let id = UUID()
    var text: String
    var symbol: String = "checkmark.circle.fill"
    var tint: Color = Theme.green
}

struct ToastHost: View {
    @Binding var message: ToastMessage?

    var body: some View {
        VStack {
            if let message = message {
                HStack(spacing: 8) {
                    Image(systemName: message.symbol)
                        .foregroundColor(message.tint)
                    Text(message.text)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.white)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(Color.black.opacity(0.9))
                .clipShape(Capsule())
                .shadow(color: .black.opacity(0.2), radius: 12, y: 6)
                .padding(.top, 4)
                .transition(.move(edge: .top).combined(with: .opacity))
                .onAppear {
                    let current = message.id
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) {
                        guard self.message?.id == current else { return }
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                            self.message = nil
                        }
                    }
                }
            }
            Spacer(minLength: 0)
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.85), value: message?.id)
        .allowsHitTesting(false)
    }
}

// MARK: - Compartir (UIActivityViewController)

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

// MARK: - Botón de barra con fondo

struct CircleIconButton: View {
    let symbol: String
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 15, weight: .semibold))
                .frame(width: 34, height: 34)
                .background(Theme.fill)
                .clipShape(Circle())
        }
        .buttonStyle(.plain)
    }
}
