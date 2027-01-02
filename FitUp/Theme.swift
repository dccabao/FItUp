import FitUpCore
import SwiftUI

/// SwiftUI has a Material too. In this app the name means the crafting one.
typealias Material = FitUpCore.Material

extension Color {
    private static func adaptive(light: UInt32, dark: UInt32) -> Color {
        func make(_ hex: UInt32) -> UIColor {
            UIColor(red: CGFloat(hex >> 16 & 0xFF) / 255, green: CGFloat(hex >> 8 & 0xFF) / 255,
                    blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
        }
        let lightColor = make(light), darkColor = make(dark)
        return Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? darkColor : lightColor })
    }

    static let arena = adaptive(light: 0xF1F2F7, dark: 0x0A0C16)
    static let card = adaptive(light: 0xFFFFFF, dark: 0x171A2B)
    static let track = adaptive(light: 0xDCDFEA, dark: 0x2B3048)
    static let onAccent = adaptive(light: 0xFFFFFF, dark: 0x0A0C16)
    static let ember = adaptive(light: 0xB34700, dark: 0xFF9F45)
    static let danger = adaptive(light: 0xB3261E, dark: 0xFF6B6B)
    static let sky = adaptive(light: 0x1F5FBF, dark: 0x6CB2FF)
    static let leaf = adaptive(light: 0x2F7A33, dark: 0x8FD67A)
    static let violet = adaptive(light: 0x7A3FC4, dark: 0xC79BFF)
}

extension View {
    func cardStyle() -> some View {
        padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.card, in: .rect(cornerRadius: 20))
    }

    func arenaBackground() -> some View {
        scrollContentBackground(.hidden).background(Color.arena.ignoresSafeArea())
    }
}

struct PrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .frame(maxWidth: .infinity, minHeight: 28)
            .padding(.vertical, 12)
            .foregroundStyle(isEnabled ? Color.onAccent : Color.secondary)
            .background(isEnabled ? Color.accentColor : Color.track, in: .capsule)
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

struct MeterBar: View {
    let fraction: Double
    var color = Color.accentColor

    var body: some View {
        Capsule().fill(Color.track)
            .overlay(alignment: .leading) {
                GeometryReader { geo in
                    Capsule().fill(color).frame(width: geo.size.width * min(max(fraction, 0), 1))
                }
            }
            .frame(height: 10)
            .clipShape(.capsule)
            .accessibilityHidden(true)
    }
}

struct AdviceBanner: View {
    let advice: BodyAdvice

    private var content: (title: String, text: String, symbol: String, color: Color) {
        switch advice {
        case .warningSigns:
            ("Stop the exercises", "See a doctor soon about the numbness, tingling, weakness or spreading pain. Go to the ER right away if you have new weakness, or changes in bladder or bowel control.", "exclamationmark.octagon.fill", .danger)
        case .highPain:
            ("Take it easy today", "Your pain is high. Go gently and skip anything that hurts.", "exclamationmark.triangle.fill", .ember)
        case .notImproving:
            ("Time for backup", "Two weeks in and the pain is not really going down. Book a physiotherapist.", "person.fill.questionmark", .sky)
        }
    }

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: content.symbol).font(.title2).foregroundStyle(content.color)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(content.title).font(.headline)
                Text(content.text).font(.subheadline)
            }
        }
        .cardStyle()
        .overlay { RoundedRectangle(cornerRadius: 20).strokeBorder(content.color, lineWidth: 2) }
        .accessibilityElement(children: .combine)
    }
}
