import SwiftUI
import AppTrackingTransparency

@main
struct CleanInvoiceApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @StateObject private var purchases = PurchaseManager.shared
    @StateObject private var ads = AdManager.shared
    @StateObject private var usage = UsageLimiter.shared
    @StateObject private var store = BizStore.shared
    @StateObject private var gate = Gate.shared
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @Environment(\.scenePhase) private var scenePhase

    init() {
        // CI / screenshots: -skipOnboarding -premium -demoData -tab N -showPaywall -onboarding -step N -calculator -showDoc -newClient
        let args = ProcessInfo.processInfo.arguments
        if args.contains("-skipOnboarding") || args.contains("-demoData") { UserDefaults.standard.set(true, forKey: "hasCompletedOnboarding") }
        if args.contains("-onboarding") { UserDefaults.standard.set(false, forKey: "hasCompletedOnboarding") }
        #if DEBUG
        if args.contains("-premium") && !PurchaseManager.shared.isPremium { PurchaseManager.shared.debugTogglePremium() }
        #endif
        if args.contains("-demoData") { BizStore.shared.loadDemo() }
    }

    private func askTracking() {
        let a = ProcessInfo.processInfo.arguments; guard !a.contains("-demoData"), !a.contains("-skipOnboarding") else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { ATTrackingManager.requestTrackingAuthorization { _ in } }
    }

    var body: some Scene {
        WindowGroup {
            Group {
                if hasCompletedOnboarding { MainTabView() } else { OnboardingView() }
            }
            .environmentObject(purchases)
            .environmentObject(ads)
            .environmentObject(usage)
            .environmentObject(store)
            .environmentObject(gate)
            .preferredColorScheme(.light)
            .tint(Theme.primary)
            .onChange(of: scenePhase) { _, phase in if phase == .active { ads.appBecameActive() } }
            .onChange(of: hasCompletedOnboarding) { _, done in if done { askTracking() } }
            .task { if hasCompletedOnboarding { askTracking() } }
        }
    }
}
