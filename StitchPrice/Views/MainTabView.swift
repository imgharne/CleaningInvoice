import SwiftUI

struct MainTabView: View {
    @EnvironmentObject var ads: AdManager
    @EnvironmentObject var gate: Gate
    @EnvironmentObject var purchases: PurchaseManager
    @EnvironmentObject var store: BizStore
    @State private var tab = 0
    @State private var market = false
    @State private var editing: Document?
    @State private var showing: Document?

    var body: some View {
        TabView(selection: $tab) {
            withBanner(PriceView(newQuote: quote))
                .tabItem { Label("Price it", systemImage: "dollarsign.circle.fill") }.tag(0)
            withBanner(ItemsView(marketMode: { market = true }))
                .tabItem { Label("Items", systemImage: "tag.fill") }.tag(1)
            withBanner(DocumentsView(open: { showing = $0 }, newQuote: { quote(nil) }, newOrder: newOrder))
                .tabItem { Label("Orders", systemImage: "hand.raised.fill") }.tag(2)
            withBanner(SalesView(marketMode: { market = true }))
                .tabItem { Label("Sales", systemImage: "chart.bar.fill") }.tag(3)
            SettingsView()
                .tabItem { Label("Settings", systemImage: "gearshape.fill") }.tag(4)
        }
        .onChange(of: tab) { _, _ in ads.trigger(.navigation) }
        .fullScreenCover(isPresented: $market, onDismiss: { ads.trigger(.toolClosed) }) { MarketModeView() }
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
            if a.contains("-market") { DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { market = true } }
            if a.contains("-showDoc"), let d = store.documents.first { DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { showing = d } }
            if a.contains("-editDoc"), let d = store.documents.first { DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { editing = d } }
        }
    }

    private func quote(_ item: Item?) {
        gate.require(.document) {
            var d = store.newDocument(.estimate)
            if let item { d.items = [LineItem(name: item.name, detail: item.category.title, qty: 1, price: item.price(store.settings))] }
            editing = d
        }
    }
    private func newOrder() {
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
                if doc.kind == .invoice && doc.status == .paid && doc.progress != .delivered {
                    Text(verbatim: doc.progress.title).font(.caption2.bold()).padding(.horizontal, 8).padding(.vertical, 3)
                        .background(Theme.primary.opacity(0.14)).foregroundStyle(Theme.primary).clipShape(Capsule())
                } else { StatusPill(status: doc.isOverdue ? nil : doc.status) }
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
