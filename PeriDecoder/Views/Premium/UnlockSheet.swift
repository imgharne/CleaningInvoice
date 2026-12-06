import SwiftUI

/// Free user tapped a Premium option: go Premium, or watch a short ad to use it today.
struct UnlockSheet: View {
    @EnvironmentObject var ads: AdManager
    let kind: Gate.Kind
    let onPremium: () -> Void
    var onUnlocked: () -> Void = {}
    @State private var failed = false

    private var icon: String {
        switch kind { case .history: return "chart.xyaxis.line"; case .report: return "doc.text.fill"; case .patterns: return "sparkles"; case .share: return "square.and.arrow.up" }
    }
    private var title: String {
        switch kind {
        case .history: return L("See your full history")
        case .report: return L("Your doctor report")
        case .patterns: return L("Decode your triggers")
        case .share: return L("Share your symptom card")
        }
    }
    private var subtitle: LocalizedStringKey {
        switch kind {
        case .history: return "Free history covers 14 days. Go Premium to see every month, or watch a short ad to unlock it today."
        case .report: return "A clear PDF of your symptoms, cycle and patterns to show your doctor. Go Premium, or watch a short ad to create it today."
        case .patterns: return "See which triggers make your symptoms worse. Go Premium, or watch a short ad to unlock it today."
        case .share: return "Go Premium, or watch a short ad to share your card today."
        }
    }

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: icon).font(.system(size: 44)).foregroundStyle(Theme.gradient).padding(.top, 28)
            Text(verbatim: title).font(.title2.bold()).multilineTextAlignment(.center)
            Text(subtitle).foregroundStyle(.secondary).multilineTextAlignment(.center)
            PrimaryButton(title: "Go Premium", icon: "crown.fill", action: onPremium)
            Button {
                ads.showRewarded { earned in
                    if earned { onUnlocked() } else { failed = true }
                }
            } label: {
                Label("Watch a short ad to unlock", systemImage: "play.rectangle.fill")
                    .font(.subheadline.weight(.semibold)).frame(maxWidth: .infinity).padding(.vertical, 13)
                    .background(Theme.primary.opacity(0.14)).clipShape(Capsule())
            }
            .buttonStyle(.plain)
            .disabled(!ads.isRewardedReady)
            .opacity(ads.isRewardedReady ? 1 : 0.5)
            if failed || !ads.isRewardedReady { Text("Ad not available right now, try again in a moment.").font(.caption).foregroundStyle(.secondary) }
            Spacer()
        }
        .padding(24)
        .presentationDetents([.medium])
        .presentationBackground(Theme.background)
    }
}
