import SwiftUI

struct MainTabView: View {
    @EnvironmentObject var ads: AdManager
    @EnvironmentObject var gate: Gate
    @EnvironmentObject var purchases: PurchaseManager
    @EnvironmentObject var store: BizStore
    @State private var tab = 0
    @State private var showCalculator = false
    @State private var editing: Document?
    @State private var showing: Document?

    var body: some View {
        TabView(selection: $tab) {
            withBanner(HomeView(newQuote: { showCalculator = true }, newInvoice: newInvoice, open: { showing = $0 }))
                .tabItem { Label("Home", systemImage: "house.fill") }.tag(0)
            withBanner(DocumentsView(open: { showing = $0 }, newQuote: { showCalculator = true }))
                .tabItem { Label("Documents", systemImage: "doc.text.fill") }.tag(1)
            withBanner(ClientsView(open: { showing = $0 }))
                .tabItem { Label("Clients", systemImage: "person.2.fill") }.tag(2)
            SettingsView()
                .tabItem { Label("Settings", systemImage: "gearshape.fill") }.tag(3)
        }
        .onChange(of: tab) { _, _ in ads.trigger(.navigation) }
        .sheet(isPresented: $showCalculator) {
            QuoteCalculatorView { doc in showCalculator = false; DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { editing = doc } }
        }
        .sheet(item: $editing) { doc in
            DocumentEditorView(doc: doc) { saved in editing = nil; DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { showing = saved } }
        }
        .sheet(item: $showing, onDismiss: { ads.trigger(.toolDone) }) { doc in
            DocumentDetailView(docID: doc.id, edit: { d in showing = nil; DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { editing = d } })
        }
        .gateHost()
        .onChange(of: ads.showUpsell) { _, show in
            if show { ads.showUpsell = false; if !purchases.isPremium { gate.showPaywall = true } }
        }
        .onAppear {
            let a = ProcessInfo.processInfo.arguments
            if let i = a.firstIndex(of: "-tab"), i + 1 < a.count, let t = Int(a[i + 1]) { tab = t }
            if a.contains("-showPaywall") { DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { gate.showPaywall = true } }
            if a.contains("-calculator") { DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { showCalculator = true } }
            if a.contains("-showDoc"), let d = store.documents.first { DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { showing = d } }
            if a.contains("-editDoc"), let d = store.documents.first { DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { editing = d } }
        }
    }

    private func newInvoice() {
        gate.require(.document) { editing = store.newDocument(.invoice) }
    }

    private func withBanner<V: View>(_ v: V) -> some View {
        v.safeAreaInset(edge: .bottom, spacing: 0) { BannerAdView().padding(.bottom, 2) }
    }
}

extension Document {
    @MainActor var clientName: String { BizStore.shared.client(clientID)?.name ?? L("No client") }
}

/// One row in document lists.
struct DocRow: View {
    @EnvironmentObject var store: BizStore
    let doc: Document
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: doc.kind == .estimate ? "doc.text.magnifyingglass" : "doc.text.fill")
                .font(.title3).foregroundStyle(Theme.primary)
                .frame(width: 42, height: 42).background(Theme.primary.opacity(0.1)).clipShape(RoundedRectangle(cornerRadius: 12))
            VStack(alignment: .leading, spacing: 3) {
                Text(verbatim: doc.clientName).font(.subheadline.bold()).foregroundStyle(Theme.ink).lineLimit(1)
                Text(verbatim: "\(doc.numberText) · \((doc.serviceDate ?? doc.date).formatted(date: .abbreviated, time: .omitted))")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 4) {
                Text(verbatim: Money.text(doc.total, store.business.currencyCode)).font(.subheadline.bold()).foregroundStyle(Theme.ink)
                StatusPill(status: doc.isOverdue ? nil : doc.status)
            }
        }
        .padding(.vertical, 4)
    }
}

struct StatusPill: View {
    let status: DocStatus?   // nil = overdue
    var body: some View {
        Text(verbatim: status?.title ?? L("Overdue")).font(.caption2.bold())
            .padding(.horizontal, 8).padding(.vertical, 3)
            .background((status?.color ?? .red).opacity(0.14)).foregroundStyle(status?.color ?? .red).clipShape(Capsule())
    }
}
