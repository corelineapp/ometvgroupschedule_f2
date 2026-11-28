import SwiftUI

enum Theme {
    static let orange = Color(red: 1, green: 0.61, blue: 0.30)
    static let teal = Color(red: 0.07, green: 0.30, blue: 0.26)
    static let peach = Color(red: 1, green: 0.79, blue: 0.58)
    static let accent = adaptive(0x9A421A, 0xFFAE76)
    static let canvas = adaptive(0xFCF5EB, 0x131E1B)
    static let surface = adaptive(0xFFFDFA, 0x202E2A)
    static let ink = adaptive(0x104D40, 0xF5EEE2)
    static let muted = adaptive(0x53655C, 0xB3C4B9)
    static let border = adaptive(0xF0E1D2, 0x3A4941)
    static let signalOrange = Color(red: 1, green: 0.54, blue: 0.20)
    static let weekendDate = adaptive(0xCF5D17, 0xFFAE76)
    static let tabSelection = adaptive(0xB84800, 0xFFAE76)
    static let sage = adaptive(0xEFEEE1, 0x28362F)
    static let sageControl = adaptive(0xECEAD9, 0x354239)
    static let sageDot = adaptive(0x8DA77D, 0xAEC7A1)
    static let selectedDay = adaptive(0xFFDAB7, 0xFFD3A9)
    static let selectedDayInk = Color(red: 0.38, green: 0.17, blue: 0.08)

    private static func adaptive(_ light: UInt32, _ dark: UInt32) -> Color {
        Color(uiColor: UIColor { traits in
            let rgb = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: CGFloat((rgb >> 16) & 255) / 255,
                           green: CGFloat((rgb >> 8) & 255) / 255,
                           blue: CGFloat(rgb & 255) / 255, alpha: 1)
        })
    }
    static let palette: [Color] = [
        orange, teal,
        Color(red: 0.36, green: 0.69, blue: 0.35),
        Color(red: 0.96, green: 0.70, blue: 0.24),
        Color(red: 0.91, green: 0.38, blue: 0.23),
        Color(red: 0.08, green: 0.33, blue: 0.29),
        Color(red: 0.61, green: 0.77, blue: 0.29),
        Color(red: 0.79, green: 0.47, blue: 0.18)
    ]

    static func color(_ index: Int) -> Color {
        palette[((index % palette.count) + palette.count) % palette.count]
    }

    static let gradient = LinearGradient(
        colors: [Color(red: 1.00, green: 0.62, blue: 0.25), Color(red: 0.91, green: 0.43, blue: 0.14)],
        startPoint: .topLeading, endPoint: .bottomTrailing
    )
}

struct CardStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: 24))
            .overlay {
                RoundedRectangle(cornerRadius: 24).strokeBorder(Theme.border, lineWidth: 1)
                    .allowsHitTesting(false)
            }
    }
}

extension View {
    func card() -> some View { modifier(CardStyle()) }
}

struct PressableStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.94 : 1)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.6), value: configuration.isPressed)
    }
}

@MainActor
enum Haptics {
    static func tap() { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
    static func select() { UISelectionFeedbackGenerator().selectionChanged() }
    static func success() { UINotificationFeedbackGenerator().notificationOccurred(.success) }
    static func warning() { UINotificationFeedbackGenerator().notificationOccurred(.warning) }
}
