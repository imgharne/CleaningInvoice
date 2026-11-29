import SwiftUI

struct HomeView: View {
    @EnvironmentObject var store: BizStore
    @EnvironmentObject var gate: Gate
    @EnvironmentObject var purchases: PurchaseManager
    let newQuote: () -> Void
    let newInvoice: () -> Void
    let open: (Document) -> Void

    private var cur: String { store.business.currencyCode }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    quoteCard
                    stats
                    if !store.overdue.isEmpty { section("Overdue", store.overdue) }
                    let up = store.upcoming()
                    if !up.isEmpty { section("Upcoming jobs", Array(up.prefix(4))) }
                    section("Recent", Array(store.documents.prefix(5)))
                    if store.documents.isEmpty {
                        Text("Your quotes and invoices will appear here.").font(.subheadline).foregroundStyle(.secondary).padding(.top, 8)
                    }
                }
                .padding(.horizontal, 16).padding(.bottom, 20)
            }
            .screenBackground()
            .navigationTitle(store.business.name.isEmpty ? L("Clean Invoice") : store.business.name)
            .toolbar {
                if !purchases.isPremium {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button { gate.showPaywall = true } label: { Label("Premium", systemImage: "crown.fill").font(.subheadline.bold()) }
                    }
                }
            }
        }
    }

    private var quoteCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Price a cleaning job").font(.title3.bold()).foregroundStyle(.white)
                    Text("Rooms, size, extras → a branded quote in 30 seconds").font(.subheadline).foregroundStyle(.white.opacity(0.9))
                }
                Spacer()
                Image(systemName: "sparkles").font(.system(size: 34)).foregroundStyle(.white)
            }
            HStack(spacing: 10) {
                Button(action: newQuote) {
                    Label("New quote", systemImage: "plus.circle.fill").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 12)
                        .background(.white).foregroundStyle(Theme.primary).clipShape(Capsule())
                }
                Button(action: newInvoice) {
                    Label("Invoice", systemImage: "doc.text.fill").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 12)
                        .background(.white.opacity(0.2)).foregroundStyle(.white).clipShape(Capsule())
                }
            }
            .buttonStyle(.plain)
            if !purchases.isPremium {
                Text(verbatim: String(format: L("%d free documents left"), store.freeLeft)).font(.caption).foregroundStyle(.white.opacity(0.85))
            }
        }
        .padding(18)
        .background(Theme.gradient)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private var stats: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            stat("Paid this month", Money.text(store.paid(inMonthOf: Date()), cur), "checkmark.circle.fill", .green)
            stat("Unpaid", Money.text(store.unpaid, cur), "clock.fill", .orange)
            stat("Open quotes", "\(store.openEstimates.count)", "doc.text.magnifyingglass", Theme.primary)
            stat("Win rate", store.winRate.map { "\(Int(($0 * 100).rounded()))%" } ?? "–", "trophy.fill", .purple)
        }
    }
    private func stat(_ t: LocalizedStringKey, _ v: String, _ icon: String, _ c: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Image(systemName: icon).foregroundStyle(c)
            Text(verbatim: v).font(.title3.bold()).foregroundStyle(Theme.ink).lineLimit(1).minimumScaleFactor(0.7)
            Text(t).font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading).card()
    }

    private func section(_ title: LocalizedStringKey, _ docs: [Document]) -> some View {
        Group {
            if !docs.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text(title).font(.headline).foregroundStyle(Theme.ink)
                    ForEach(docs) { d in
                        Button { open(d) } label: { DocRow(doc: d) }.buttonStyle(.plain)
                        if d.id != docs.last?.id { Divider() }
                    }
                }
                .card()
            }
        }
    }
}
