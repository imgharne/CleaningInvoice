import SwiftUI
import Charts

/// Tab 4: money in, profit, best sellers.
struct SalesView: View {
    @EnvironmentObject var store: BizStore
    @EnvironmentObject var gate: Gate
    @State private var adding = false
    let marketMode: () -> Void
    private var cur: String { store.business.currencyCode }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    let month = store.sales(in: store.monthRange())
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                        stat("Sales this month", Money.text(store.revenue(month), cur), "dollarsign.circle.fill", Theme.primary)
                        stat("Profit this month", Money.text(store.profit(month).rounded(), cur), "chart.line.uptrend.xyaxis", .green)
                        stat("Items sold", "\(month.reduce(0) { $0 + $1.qty })", "bag.fill", .orange)
                        stat("Open orders", "\(store.openOrders.count)", "hand.raised.fill", .purple)
                    }
                    chart
                    insights(month)
                    recent
                }
                .padding(.horizontal, 16).padding(.bottom, 24)
            }
            .screenBackground()
            .navigationTitle("Sales")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button(action: marketMode) { Image(systemName: "tent.fill") } }
                ToolbarItem(placement: .primaryAction) { Button { adding = true } label: { Image(systemName: "plus.circle.fill").font(.title3) } }
            }
            .sheet(isPresented: $adding) { AddSaleView() }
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

    private var chart: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Last 6 months").font(.headline).foregroundStyle(Theme.ink)
            Chart(store.monthly(), id: \.0) { m in
                BarMark(x: .value("Month", m.0, unit: .month), y: .value("Sales", m.1))
                    .foregroundStyle(Theme.gradient).cornerRadius(6)
            }
            .chartXAxis { AxisMarks(values: .stride(by: .month)) { _ in AxisValueLabel(format: .dateTime.month(.abbreviated)) } }
            .frame(height: 160)
        }
        .card()
    }

    @ViewBuilder private func insights(_ month: [Sale]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Best sellers").font(.headline).foregroundStyle(Theme.ink)
                Spacer()
                if !gate.isUnlocked(.insights) { PremiumBadge() }
            }
            if gate.isUnlocked(.insights) {
                let best = store.bestSellers(store.sales)
                ForEach(Array(best.prefix(5).enumerated()), id: \.offset) { i, b in
                    HStack {
                        Text(verbatim: "\(i + 1)").font(.caption.bold()).foregroundStyle(.white).frame(width: 22, height: 22).background(Theme.primary).clipShape(Circle())
                        Text(verbatim: b.0).font(.subheadline).foregroundStyle(Theme.ink).lineLimit(1)
                        Spacer()
                        Text(verbatim: String(format: L("%d sold"), b.1)).font(.caption).foregroundStyle(.secondary)
                        Text(verbatim: Money.text(b.2, cur)).font(.subheadline.bold()).foregroundStyle(Theme.ink)
                    }
                }
                if best.isEmpty { Text("Your best sellers will appear here.").font(.caption).foregroundStyle(.secondary) }
                Divider()
                Text("Where you sell").font(.subheadline.bold()).foregroundStyle(Theme.ink)
                let ch = store.byChannel(store.sales); let tot = max(store.revenue(store.sales), 1)
                ForEach(ch, id: \.0) { c in
                    HStack {
                        Label(c.0.title, systemImage: c.0.icon).font(.caption).frame(width: 120, alignment: .leading)
                        GeometryReader { g in Capsule().fill(Theme.gradient).frame(width: max(6, g.size.width * c.1 / tot)) }.frame(height: 10)
                        Text(verbatim: Money.text(c.1, cur)).font(.caption.bold()).frame(width: 64, alignment: .trailing)
                    }
                }
            } else {
                Text("See your best sellers, profit per item and where you sell most.").font(.subheadline).foregroundStyle(.secondary)
                Button { gate.require(.insights) {} } label: {
                    Label("Unlock insights", systemImage: "lock.open.fill").font(.subheadline.bold()).frame(maxWidth: .infinity).padding(.vertical, 11)
                        .background(Theme.primary.opacity(0.12)).foregroundStyle(Theme.primary).clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .card()
    }

    private var recent: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Recent sales").font(.headline).foregroundStyle(Theme.ink)
            ForEach(store.sales.prefix(12)) { s in
                HStack {
                    Image(systemName: s.channel.icon).foregroundStyle(Theme.primary).frame(width: 26)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: s.qty > 1 ? "\(s.name) × \(s.qty)" : s.name).font(.subheadline).foregroundStyle(Theme.ink).lineLimit(1)
                        Text(verbatim: "\(s.channel.title) · \(s.date.formatted(date: .abbreviated, time: .omitted))").font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Text(verbatim: Money.text(s.total, cur)).font(.subheadline.bold()).foregroundStyle(Theme.ink)
                }
                .contextMenu { Button(role: .destructive) { store.delete(s) } label: { Label("Delete", systemImage: "trash") } }
            }
            if store.sales.isEmpty { Text("Tap Sell on an item, or use Market day mode.").font(.caption).foregroundStyle(.secondary) }
        }
        .card()
    }
}

struct AddSaleView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var store: BizStore
    @State private var sale = Sale(name: "")

    var body: some View {
        NavigationStack {
            Form {
                Picker("Item", selection: $sale.itemID) {
                    Text("Other").tag(UUID?.none)
                    ForEach(store.items) { Text($0.name).tag(UUID?.some($0.id)) }
                }
                if sale.itemID == nil { TextField("What did you sell?", text: $sale.name) }
                Stepper(value: $sale.qty, in: 1...999) { Text(verbatim: String(format: L("Quantity: %d"), sale.qty)) }
                HStack { Text("Price each"); Spacer(); TextField("0", value: $sale.price, format: .number).keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(width: 90) }
                Picker("Where", selection: $sale.channel) { ForEach(Channel.allCases) { Text($0.title).tag($0) } }
                DatePicker("Date", selection: $sale.date, displayedComponents: .date)
            }
            .navigationTitle("Add sale")
            .navigationBarTitleDisplayMode(.inline)
            .onChange(of: sale.itemID) { _, id in
                if let it = store.item(id) { sale.name = it.name; sale.price = it.price(store.settings); sale.cost = it.materials(store.settings) }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        if sale.channel == .etsy { sale.fees = (sale.total * store.settings.etsyPercent / 100 + store.settings.etsyFixed).rounded(toPlaces: 2) }
                        if let it = store.item(sale.itemID) { store.adjustStock(it, -sale.qty) }
                        store.add(sale); dismiss()
                    }
                    .bold().disabled(sale.name.isEmpty || sale.price <= 0)
                }
            }
        }
    }
}

/// Big buttons for a craft-fair table: tap an item to record a sale.
struct MarketModeView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var store: BizStore
    @State private var lastSold: String?
    private var cur: String { store.business.currencyCode }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    let today = store.todaySales.filter { $0.channel == .market }
                    VStack(spacing: 4) {
                        Text("Today at the market").font(.subheadline.bold()).foregroundStyle(.white.opacity(0.85))
                        Text(verbatim: Money.text(store.revenue(today), cur)).font(.system(size: 48, weight: .bold, design: .rounded)).foregroundStyle(.white)
                            .contentTransition(.numericText()).animation(.snappy, value: store.revenue(today))
                        Text(verbatim: String(format: L("%d items sold"), today.reduce(0) { $0 + $1.qty })).font(.subheadline).foregroundStyle(.white.opacity(0.9))
                    }
                    .frame(maxWidth: .infinity).padding(.vertical, 20).background(Theme.gradient).clipShape(RoundedRectangle(cornerRadius: 22))
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                        ForEach(store.items) { it in
                            Button {
                                store.sell(it, channel: .market)
                                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                                withAnimation { lastSold = it.name }
                            } label: {
                                VStack(spacing: 8) {
                                    ItemThumb(item: it, size: 70)
                                    Text(verbatim: it.name).font(.subheadline.bold()).foregroundStyle(Theme.ink).lineLimit(1)
                                    Text(verbatim: Money.text(it.price(store.settings), cur)).font(.headline).foregroundStyle(Theme.primary)
                                    Text(verbatim: String(format: L("%d in stock"), it.stock)).font(.caption2).foregroundStyle(it.stock == 0 ? .red : .secondary)
                                }
                                .frame(maxWidth: .infinity).padding(12).background(.white).clipShape(RoundedRectangle(cornerRadius: 18))
                                .shadow(color: .black.opacity(0.05), radius: 6, y: 2)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    if let undo = store.todaySales.first(where: { $0.channel == .market }) {
                        Button { store.delete(undo); lastSold = nil } label: {
                            Label(String(format: L("Undo: %@"), undo.name), systemImage: "arrow.uturn.backward").font(.subheadline)
                        }
                    }
                }
                .padding(16)
            }
            .screenBackground()
            .navigationTitle("Market day")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() }.bold() } }
        }
    }
}
