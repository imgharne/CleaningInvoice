import SwiftUI

/// Tab 2: your catalog — stock, timer, quick sell.
struct ItemsView: View {
    @EnvironmentObject var store: BizStore
    @EnvironmentObject var gate: Gate
    @State private var editing: Item?
    @State private var search = ""
    @State private var selling: Item?
    let marketMode: () -> Void

    private var cur: String { store.business.currencyCode }
    private var list: [Item] { store.items.filter { search.isEmpty || $0.name.localizedCaseInsensitiveContains(search) } }

    var body: some View {
        NavigationStack {
            List {
                if !store.items.isEmpty {
                    Section {
                        Button(action: marketMode) {
                            HStack(spacing: 12) {
                                Image(systemName: "tent.fill").font(.title2).foregroundStyle(.white)
                                    .frame(width: 46, height: 46).background(Theme.gradient).clipShape(RoundedRectangle(cornerRadius: 12))
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Market day mode").font(.headline).foregroundStyle(Theme.ink)
                                    Text("Tap to sell, see today's total").font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                Image(systemName: "chevron.right").foregroundStyle(.secondary)
                            }
                        }
                    }
                }
                Section {
                    ForEach(list) { it in row(it) }
                        .onDelete { idx in idx.map { list[$0] }.forEach(store.delete) }
                    if store.items.isEmpty {
                        VStack(spacing: 8) {
                            Image(systemName: "tag.fill").font(.largeTitle).foregroundStyle(Theme.gradient)
                            Text("No items yet").font(.headline)
                            Text("Price something in the calculator and save it here.").font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity).padding(.vertical, 24)
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .screenBackground()
            .searchable(text: $search, prompt: "Search items")
            .navigationTitle("My items")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button { gate.require(.item) { editing = Item() } } label: { Image(systemName: "plus.circle.fill").font(.title3) }
                }
            }
            .sheet(item: $editing) { ItemEditorView(item: $0) }
            .confirmationDialog("Where did you sell it?", isPresented: Binding(get: { selling != nil }, set: { if !$0 { selling = nil } }), titleVisibility: .visible) {
                ForEach(Channel.allCases) { c in
                    Button(c.title) { if let s = selling { store.sell(s, channel: c) }; selling = nil }
                }
            }
        }
    }

    private func row(_ it: Item) -> some View {
        let timing = store.timing == it.id
        return HStack(spacing: 12) {
            Button { editing = it } label: {
                HStack(spacing: 12) {
                    ItemThumb(item: it)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(verbatim: it.name).font(.subheadline.bold()).foregroundStyle(Theme.ink).lineLimit(1)
                        Text(verbatim: "\(Money.text(it.price(store.settings), cur)) · \(Dur.text(it.minutes))").font(.caption).foregroundStyle(.secondary)
                        Text(verbatim: String(format: L("%d in stock"), it.stock)).font(.caption2.bold())
                            .foregroundStyle(it.stock == 0 ? .red : Theme.primary)
                    }
                }
            }
            .buttonStyle(.plain)
            Spacer()
            Button { timing ? store.stopTimer() : store.startTimer(it) } label: {
                Image(systemName: timing ? "stop.circle.fill" : "timer").font(.title2).foregroundStyle(timing ? .red : Theme.primary)
            }
            .buttonStyle(.plain)
            Button { selling = it } label: {
                Text("Sell").font(.caption.bold()).padding(.horizontal, 12).padding(.vertical, 7)
                    .background(Theme.gradient).foregroundStyle(.white).clipShape(Capsule())
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 2)
        .overlay(alignment: .bottomLeading) {
            if timing, let s = store.timingStart {
                Text(s, style: .timer).font(.caption2.monospacedDigit().bold()).foregroundStyle(.red).offset(x: 64, y: 10)
            }
        }
    }
}

struct ItemEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var store: BizStore
    @State var item: Item
    @State private var useCustom = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    PriceCard(item: item)
                    ItemForm(item: $item)
                    VStack(alignment: .leading, spacing: 10) {
                        Toggle("Set my own price", isOn: $useCustom)
                        if useCustom {
                            HStack {
                                Text("Selling price")
                                Spacer()
                                TextField("0", value: Binding(get: { item.customPrice ?? item.breakdown(store.settings).retail }, set: { item.customPrice = $0 }), format: .number)
                                    .keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(width: 90).font(.headline)
                            }
                        }
                        Stepper(value: $item.stock, in: 0...999) { Text(verbatim: String(format: L("%d in stock"), item.stock)) }
                        TextField("Notes (pattern, hook size…)", text: $item.notes, axis: .vertical).lineLimit(1...4)
                    }
                    .card()
                }
                .padding(16)
            }
            .screenBackground()
            .navigationTitle(item.name.isEmpty ? L("New item") : item.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        if !useCustom { item.customPrice = nil }
                        store.upsert(item); dismiss()
                    }
                    .bold().disabled(item.name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear { useCustom = item.customPrice != nil }
        }
    }
}
