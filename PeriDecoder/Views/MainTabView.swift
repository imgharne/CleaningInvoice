import SwiftUI

struct MainTabView: View {
    @EnvironmentObject var ads: AdManager
    @EnvironmentObject var gate: Gate
    @EnvironmentObject var purchases: PurchaseManager
    @State private var tab = 0
    @State private var symptom: Symptom?

    var body: some View {
        TabView(selection: $tab) {
            screen(TodayView(open: open))
                .tabItem { Label("Today", systemImage: "sun.horizon.fill") }.tag(0)
            screen(DecoderView(open: open))
                .tabItem { Label("Decoder", systemImage: "sparkles") }.tag(1)
            screen(InsightsView(open: open))
                .tabItem { Label("Insights", systemImage: "chart.xyaxis.line") }.tag(2)
            screen(SettingsView())
                .tabItem { Label("Settings", systemImage: "gearshape.fill") }.tag(3)
        }
        .onChange(of: tab) { _, _ in ads.trigger(.navigation) }
        .sheet(item: $symptom, onDismiss: { ads.trigger(.category) }) { SymptomDetailView(symptom: $0) }
        .gateHost(.root)
        .onChange(of: ads.showUpsell) { _, show in
            if show { ads.showUpsell = false; if !purchases.isPremium { gate.showPaywall = true } }
        }
        .onAppear {
            let a = ProcessInfo.processInfo.arguments
            if let i = a.firstIndex(of: "-tab"), i + 1 < a.count, let t = Int(a[i + 1]) { tab = t }
            if a.contains("-showPaywall") { DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { gate.showPaywall = true } }
            if let i = a.firstIndex(of: "-symptom"), i + 1 < a.count, let s = SymptomLibrary.symptom(a[i + 1]) {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { symptom = s }
            }
        }
    }

    private func open(_ s: Symptom) { symptom = s }

    private func screen<V: View>(_ v: V) -> some View {
        v.safeAreaInset(edge: .bottom, spacing: 0) { BannerAdView().padding(.bottom, 2) }
    }
}
