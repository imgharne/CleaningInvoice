import SwiftUI
import Combine

/// "Can the user do this?" + unlock sheet / paywall. Free users unlock a Premium tool for today with a rewarded ad.
@MainActor
final class Gate: ObservableObject {
    static let shared = Gate()

    enum Kind: String, Equatable { case document, client, item, yarn, insights }
    struct Request: Identifiable { let id = UUID(); let kind: Kind; let onUnlocked: () -> Void }

    @Published var request: Request?
    @Published var showPaywall = false
    /// Which screen presents the unlock sheet / paywall (the root, or an open editor sheet).
    @Published var host = "root"

    var premium: Bool { PurchaseManager.shared.isPremium }
    private var usage: UsageLimiter { .shared }

    func require(_ k: Kind, _ action: @escaping () -> Void) {
        if isUnlocked(k) { action(); return }
        request = Request(kind: k) { [weak self] in
            if k == .document { BizStore.shared.grantBonusDocument() } else { self?.usage.unlock(k.rawValue) }
            self?.objectWillChange.send(); action()
        }
    }
    func isUnlocked(_ k: Kind) -> Bool {
        if premium { return true }
        switch k {
        case .document: return BizStore.shared.freeLeft > 0
        case .client: return BizStore.shared.clients.count < AppConfig.freeClients || usage.isUnlocked(k.rawValue)
        case .item: return BizStore.shared.items.count < AppConfig.freeItems || usage.isUnlocked(k.rawValue)
        case .yarn: return BizStore.shared.yarns.count < AppConfig.freeYarns || usage.isUnlocked(k.rawValue)
        default: return usage.isUnlocked(k.rawValue)
        }
    }
    var isPremium: Bool { premium }
}

struct GateHost: ViewModifier {
    @EnvironmentObject var gate: Gate
    let name: String
    func body(content: Content) -> some View {
        content
            .sheet(item: Binding(get: { gate.host == name ? gate.request : nil }, set: { gate.request = $0 })) { req in
                UnlockSheet(kind: req.kind, onPremium: {
                    gate.request = nil
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { gate.showPaywall = true }
                }, onUnlocked: {
                    gate.request = nil
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { req.onUnlocked() }
                })
            }
            .fullScreenCover(isPresented: Binding(get: { gate.host == name && gate.showPaywall }, set: { gate.showPaywall = $0 })) { PaywallView() }
    }
}
extension View {
    func gateHost(_ name: String = "root") -> some View { modifier(GateHost(name: name)) }
    /// Use on sheets that can ask for Premium: they become the host while open.
    func gateSheetHost(_ name: String) -> some View {
        modifier(GateHost(name: name))
            .onAppear { Gate.shared.host = name }
            .onDisappear { if Gate.shared.host == name { Gate.shared.host = "root" } }
    }
}

struct UnlockSheet: View {
    @EnvironmentObject var ads: AdManager
    let kind: Gate.Kind
    let onPremium: () -> Void
    var onUnlocked: () -> Void = {}
    @State private var failed = false

    private var info: (String, LocalizedStringKey, LocalizedStringKey, LocalizedStringKey) {
        switch kind {
        case .document: return ("doc.badge.plus", "You've used your free documents", "Go Premium for unlimited quotes and invoices without the watermark, or watch a short ad to create one more.", "Watch an ad: +1 document")
        case .client: return ("person.badge.plus", "Add more clients", "Free accounts keep 5 clients. Go Premium for unlimited clients, or watch a short ad to add more today.", "Watch an ad to unlock today")
        case .item: return ("tag.fill", "Price more items", "Free accounts keep 5 items. Go Premium for unlimited items, or watch a short ad to add more today.", "Watch an ad to unlock today")
        case .yarn: return ("basket.fill", "Grow your yarn stash", "Free accounts keep 5 yarns. Go Premium for an unlimited stash, or watch a short ad to add more today.", "Watch an ad to unlock today")
        case .insights: return ("chart.bar.fill", "Sales & profit insights", "See your best sellers, profit per hour and sales by channel. Go Premium, or watch a short ad to see them today.", "Watch an ad to unlock today")
        }
    }

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: info.0).font(.system(size: 44)).foregroundStyle(Theme.gradient).padding(.top, 28)
            Text(info.1).font(.title2.bold()).multilineTextAlignment(.center)
            Text(info.2).foregroundStyle(.secondary).multilineTextAlignment(.center)
            PrimaryButton(title: "Try Premium free", icon: "crown.fill", action: onPremium)
            Button {
                ads.showRewarded { earned in if earned { onUnlocked() } else { failed = true } }
            } label: {
                Label(info.3, systemImage: "play.rectangle.fill")
                    .font(.subheadline.weight(.semibold)).frame(maxWidth: .infinity).padding(.vertical, 13)
                    .background(Theme.primary.opacity(0.14)).clipShape(Capsule())
            }
            .buttonStyle(.plain)
            .disabled(!ads.isRewardedReady).opacity(ads.isRewardedReady ? 1 : 0.5)
            if failed || !ads.isRewardedReady { Text("Ad not available right now, try again in a moment.").font(.caption).foregroundStyle(.secondary) }
            Spacer()
        }
        .padding(24)
        .presentationDetents([.medium])
        .presentationBackground(Theme.background)
    }
}
