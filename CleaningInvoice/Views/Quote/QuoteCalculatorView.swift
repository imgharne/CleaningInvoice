import SwiftUI

/// The "aha" screen: price a cleaning job live, then turn it into an estimate.
struct QuoteCalculatorView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var store: BizStore
    @EnvironmentObject var gate: Gate
    @State private var job = Job()
    @State private var clientID: UUID?
    @State private var newClient = false
    let done: (Document) -> Void

    private var cur: String { store.business.currencyCode }
    private var lines: [LineItem] { job.lines(store.pricing) }
    private var subtotal: Double { lines.reduce(0) { $0 + $1.total } }
    private var discount: Double { subtotal * job.discountPercent(store.pricing) / 100 }
    private var total: Double { subtotal - discount }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    typeGrid
                    if job.type != .office { roomsCard }
                    sizeCard
                    optionsCard
                    addOnsCard
                    clientCard
                }
                .padding(16).padding(.bottom, 120)
            }
            .screenBackground()
            .safeAreaInset(edge: .bottom) { priceBar }
            .navigationTitle("New quote")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
            .sheet(isPresented: $newClient) { ClientEditorView(client: Client()) { c in clientID = c.id; job.frequency = c.frequency } }
        }
        .onAppear {
            if ProcessInfo.processInfo.arguments.contains("-demoData") {
                job = Job(type: .deep, bedrooms: 3, bathrooms: 2, sqft: 1600, condition: .average, pets: true, frequency: .biweekly,
                          addOns: Array(store.pricing.addOns.prefix(2).map(\.id)))
                clientID = store.clients.first?.id
            }
        }
    }

    private var typeGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
            ForEach(CleaningType.allCases) { t in
                Button { withAnimation(.snappy) { job.type = t } } label: {
                    VStack(spacing: 6) {
                        Image(systemName: t.icon).font(.title3)
                        Text(verbatim: t.title).font(.caption.weight(.semibold)).multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.8)
                    }
                    .frame(maxWidth: .infinity, minHeight: 72).padding(6)
                    .background(job.type == t ? AnyShapeStyle(Theme.gradient) : AnyShapeStyle(Color.white))
                    .foregroundStyle(job.type == t ? .white : Theme.ink)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .shadow(color: .black.opacity(0.04), radius: 4, y: 2)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var roomsCard: some View {
        HStack(spacing: 12) {
            counter("Bedrooms", "bed.double.fill", $job.bedrooms, 0...10)
            counter("Bathrooms", "shower.fill", $job.bathrooms, 0...10)
        }
    }
    private func counter(_ title: LocalizedStringKey, _ icon: String, _ v: Binding<Int>, _ r: ClosedRange<Int>) -> some View {
        VStack(spacing: 8) {
            Label(title, systemImage: icon).font(.caption.bold()).foregroundStyle(.secondary)
            HStack {
                Button { if v.wrappedValue > r.lowerBound { v.wrappedValue -= 1 } } label: { Image(systemName: "minus.circle.fill").font(.title2) }
                Text(verbatim: "\(v.wrappedValue)").font(.title.bold()).frame(minWidth: 40).foregroundStyle(Theme.ink)
                Button { if v.wrappedValue < r.upperBound { v.wrappedValue += 1 } } label: { Image(systemName: "plus.circle.fill").font(.title2) }
            }
            .buttonStyle(.plain).foregroundStyle(Theme.primary)
        }
        .frame(maxWidth: .infinity).card()
    }

    private var sizeCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label("Size", systemImage: "square.dashed").font(.caption.bold()).foregroundStyle(.secondary)
                Spacer()
                Text(verbatim: String(format: L("%d sq ft"), job.sqft)).font(.headline).foregroundStyle(Theme.ink)
            }
            Slider(value: Binding(get: { Double(job.sqft) }, set: { job.sqft = Int($0 / 50) * 50 }), in: 300...(job.type == .office ? 20000 : 6000))
        }
        .card()
    }

    private var optionsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Condition").font(.caption.bold()).foregroundStyle(.secondary)
            Picker("", selection: $job.condition) { ForEach(Condition.allCases) { Text(verbatim: $0.title).tag($0) } }.pickerStyle(.segmented)
            Text("How often").font(.caption.bold()).foregroundStyle(.secondary)
            Picker("", selection: $job.frequency) { ForEach(Frequency.allCases) { Text(verbatim: $0.title).tag($0) } }.pickerStyle(.segmented)
            Toggle(isOn: $job.pets) { Label("Pets in the home", systemImage: "pawprint.fill").font(.subheadline) }
        }
        .card()
    }

    private var addOnsCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Extras").font(.caption.bold()).foregroundStyle(.secondary)
            FlowLayout(spacing: 8) {
                ForEach(store.pricing.addOns) { a in
                    let on = job.addOns.contains(a.id)
                    Button {
                        if on { job.addOns.removeAll { $0 == a.id } } else { job.addOns.append(a.id) }
                    } label: {
                        Text(verbatim: "\(a.name) +\(Money.text(a.price, cur))").font(.caption.weight(.semibold))
                            .padding(.horizontal, 10).padding(.vertical, 7)
                            .background(on ? Theme.primary : Theme.primary.opacity(0.08))
                            .foregroundStyle(on ? .white : Theme.ink).clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .card()
    }

    private var clientCard: some View {
        HStack {
            Label("Client", systemImage: "person.fill").font(.subheadline.bold()).foregroundStyle(Theme.ink)
            Spacer()
            Menu {
                if gate.isUnlocked(.client) { Button { newClient = true } label: { Label("New client", systemImage: "plus") } }
                ForEach(store.clients) { c in Button(c.name) { clientID = c.id; job.frequency = c.frequency } }
            } label: {
                Text(verbatim: store.client(clientID)?.name ?? L("Choose")).font(.subheadline.bold())
            }
        }
        .card()
    }

    private var priceBar: some View {
        VStack(spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Estimated price").font(.caption).foregroundStyle(.secondary)
                    Text(verbatim: Money.text(total, cur)).font(.system(size: 34, weight: .bold, design: .rounded)).foregroundStyle(Theme.ink)
                        .contentTransition(.numericText()).animation(.snappy, value: total)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    if discount > 0 {
                        Text(verbatim: String(format: L("%@%% recurring discount"), PDFMaker.clean(job.discountPercent(store.pricing)))).font(.caption).foregroundStyle(.green)
                    }
                    Text(verbatim: String(format: L("≈ %@ h of work"), String(format: "%.1f", job.hours(store.pricing, total: total)))).font(.caption).foregroundStyle(.secondary)
                }
            }
            PrimaryButton(title: "Create quote", icon: "doc.badge.plus") {
                var d = store.newDocument(.estimate)
                d.items = lines; d.discountPercent = job.discountPercent(store.pricing); d.clientID = clientID
                d.frequency = job.frequency
                d.serviceDate = Calendar.current.date(byAdding: .day, value: 2, to: Date())
                if gate.isUnlocked(.document) { done(d) } else {
                    // The unlock sheet lives on the root screen: close the calculator first.
                    dismiss()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { gate.require(.document) { done(d) } }
                }
            }
        }
        .padding(16)
        .background(.ultraThinMaterial)
    }
}

/// Simple wrapping layout for chips.
struct FlowLayout: Layout {
    var spacing: CGFloat = 8
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let w = proposal.width ?? 300; var x: CGFloat = 0, y: CGFloat = 0, row: CGFloat = 0
        for s in subviews {
            let sz = s.sizeThatFits(.unspecified)
            if x + sz.width > w { x = 0; y += row + spacing; row = 0 }
            x += sz.width + spacing; row = max(row, sz.height)
        }
        return CGSize(width: w, height: y + row)
    }
    func placeSubviews(in b: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = b.minX, y = b.minY, row: CGFloat = 0
        for s in subviews {
            let sz = s.sizeThatFits(.unspecified)
            if x + sz.width > b.maxX { x = b.minX; y += row + spacing; row = 0 }
            s.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(sz))
            x += sz.width + spacing; row = max(row, sz.height)
        }
    }
}
