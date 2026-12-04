import SwiftUI
import UIKit

enum Theme {
    static let blue = Color(red: 0.0, green: 0.478, blue: 1.0)
    static let green = Color(red: 0.204, green: 0.780, blue: 0.349)
    static let red = Color(red: 1.0, green: 0.231, blue: 0.188)
    static let orange = Color(red: 1.0, green: 0.584, blue: 0.0)

    static let groupedBackground = Color(uiColor: .systemGroupedBackground)
    static let card = Color(uiColor: .secondarySystemGroupedBackground)
    static let fill = Color(uiColor: .tertiarySystemFill)
    static let label = Color(uiColor: .label)
    static let secondaryLabel = Color(uiColor: .secondaryLabel)
    static let tertiaryLabel = Color(uiColor: .tertiaryLabel)
    static let separator = Color(uiColor: .separator)
}

enum Haptic {
    static func tap() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    static func success() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    static func warning() {
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
    }
}
