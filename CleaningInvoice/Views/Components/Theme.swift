import SwiftUI

enum Theme {
    static let primary   = Color.accentColor                                   // clean teal
    static let secondary = Color(red: 0.20, green: 0.75, blue: 0.55)            // fresh green
    static let gradient  = LinearGradient(colors: [primary, secondary], startPoint: .leading, endPoint: .trailing)
    static let background = Color(red: 0.96, green: 0.97, blue: 0.98)
    static let cardColor = Color.white
    static let ink = Color(red: 0.08, green: 0.12, blue: 0.18)
    static let bgGradient = LinearGradient(colors: [Color(red: 0.90, green: 0.96, blue: 0.98), background], startPoint: .top, endPoint: .bottom)
}

struct CardStyle: ViewModifier {
    func body(content: Content) -> some View {
        content.padding(16)
            .background(Theme.cardColor)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .shadow(color: .black.opacity(0.05), radius: 8, y: 3)
    }
}
extension View {
    func card() -> some View { modifier(CardStyle()) }
    func screenBackground() -> some View { background(Theme.bgGradient.ignoresSafeArea()) }
}

struct PrimaryButton: View {
    let title: LocalizedStringKey
    var icon: String? = nil
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let icon { Image(systemName: icon) }
                Text(title).fontWeight(.semibold)
            }
            .frame(maxWidth: .infinity).padding(.vertical, 16)
            .foregroundStyle(.white).background(Theme.gradient).clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

struct PremiumBadge: View {
    var body: some View {
        Image(systemName: "crown.fill").font(.system(size: 9, weight: .bold))
            .padding(4).background(Theme.gradient).foregroundStyle(.white).clipShape(Circle())
    }
}

/// Animated hero symbol used in onboarding and the paywall.
struct SpinningFan: View {
    var spinning: Bool
    var speed: Double = 1
    var size: CGFloat = 120
    var icon: String = AppConfig.heroIcon
    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: !spinning)) { ctx in
            let t = ctx.date.timeIntervalSinceReferenceDate
            Image(systemName: icon).font(.system(size: size * 0.7)).foregroundStyle(Theme.gradient)
                .scaleEffect(spinning ? 1 + 0.05 * sin(t * 2.2) : 1)
        }
        .frame(width: size * 1.25, height: size * 1.25)
        .background(Circle().fill(Theme.primary.opacity(0.10)))
    }
}

/// Localize a runtime string through Localizable.strings.
func L(_ key: String) -> String { NSLocalizedString(key, comment: "") }
