import SwiftUI

/// Tab 1: the price calculator (the "aha" screen).
struct PriceView: View {
    @EnvironmentObject var store: BizStore
    @EnvironmentObject var gate: Gate
    @EnvironmentObject var purchases: PurchaseManager
    @EnvironmentObject var ads: AdManager
    @State private var item = Item()
    @State private var saved = false
    let newQuote: (Item) -> Void

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    PriceCard(item: item)
                    ItemForm(item: $item)
                    HStack(spacing: 10) {
                        Button { save() } label: {
                            Label(saved ? "Saved" : "Save item", systemImage: saved ? "checkmark" : "tag.fill")
                                .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 14)
                                .background(Theme.gradient).foregroundStyle(.white).clipShape(Capsule())
                        }
                        Button { newQuote(item) } label: {
                            Label("Quote", systemImage: "doc.text.fill")
                                .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 14)
                                .background(Theme.primary.opacity(0.12)).foregroundStyle(Theme.primary).clipShape(Capsule())
                        }
                    }
                    .buttonStyle(.plain)
                    .disabled(item.name.trimmingCharacters(in: .whitespaces).isEmpty)
                    if item.name.trimmingCharacters(in: .whitespaces).isEmpty {
                        Text("Give your item a name to save it or quote it.").font(.caption).foregroundStyle(.secondary)
                    }
                }
                .padding(.horizontal, 16).padding(.bottom, 24)
            }
            .scrollDismissesKeyboard(.interactively)
            .screenBackground()
            .navigationTitle("Price it")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { item = Item(); saved = false } label: { Image(systemName: "arrow.counterclockwise") }
                }
                if !purchases.isPremium {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button { gate.showPaywall = true } label: { Label("Premium", systemImage: "crown.fill").font(.subheadline.bold()) }
                    }
                }
            }
            .onChange(of: item) { _, _ in saved = false }
            .onAppear {
                if ProcessInfo.processInfo.arguments.contains("-demoData"), item.name.isEmpty, var x = store.items.first {
                    x.id = UUID(); item = x
                }
            }
        }
    }

    private func save() {
        gate.require(.item) {
            store.upsert(item)
            saved = true
            ads.trigger(.toolDone)
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { item = Item(); saved = false }
        }
    }
}
