import SwiftUI

struct YarnStashView: View {
    @EnvironmentObject var store: BizStore
    @EnvironmentObject var gate: Gate
    @State private var editing: Yarn?
    private var cur: String { store.business.currencyCode }

    var body: some View {
        List {
            Section {
                HStack {
                    VStack(alignment: .leading) {
                        Text("Stash value").font(.caption).foregroundStyle(.secondary)
                        Text(verbatim: Money.text(store.yarns.reduce(0) { $0 + $1.skeins * $1.pricePerSkein }, cur)).font(.title2.bold())
                    }
                    Spacer()
                    VStack(alignment: .trailing) {
                        Text("Skeins").font(.caption).foregroundStyle(.secondary)
                        Text(verbatim: "\(Int(store.yarns.reduce(0) { $0 + $1.skeins }))").font(.title2.bold())
                    }
                }
            }
            Section {
                ForEach(store.yarns) { y in
                    Button { editing = y } label: {
                        HStack {
                            Circle().fill(Theme.gradient).frame(width: 34, height: 34).overlay(Image(systemName: "circle.dotted").foregroundStyle(.white))
                            VStack(alignment: .leading, spacing: 2) {
                                Text(verbatim: y.label).font(.subheadline.bold()).foregroundStyle(Theme.ink)
                                Text(verbatim: "\(y.weight) · \(Int(y.gramsPerSkein)) g · \(Money.text(y.pricePerSkein, cur))").font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text(verbatim: String(format: L("%@ skeins"), PDFMaker.clean(y.skeins))).font(.caption.bold()).foregroundStyle(Theme.primary)
                        }
                    }
                    .buttonStyle(.plain)
                }
                .onDelete { idx in idx.map { store.yarns[$0] }.forEach(store.delete) }
                if store.yarns.isEmpty { Text("Add your yarns once and their cost fills in automatically when you price an item.").foregroundStyle(.secondary) }
            }
        }
        .navigationTitle("Yarn stash")
        .toolbar { Button { gate.require(.yarn) { editing = Yarn() } } label: { Image(systemName: "plus.circle.fill") } }
        .sheet(item: $editing) { YarnEditor(yarn: $0) }
    }
}

struct YarnEditor: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var store: BizStore
    @State var yarn: Yarn
    static let weights = ["Lace", "Fingering", "Sport", "DK", "Worsted", "Aran", "Bulky", "Super Bulky", "Jumbo"]

    var body: some View {
        NavigationStack {
            Form {
                TextField("Brand / yarn name", text: $yarn.name)
                TextField("Color", text: $yarn.color)
                Picker("Weight", selection: $yarn.weight) { ForEach(Self.weights, id: \.self) { Text($0) } }
                row("Grams per skein", $yarn.gramsPerSkein)
                row("Yards per skein", $yarn.yardsPerSkein)
                row("Price per skein", $yarn.pricePerSkein)
                row("Skeins in stash", $yarn.skeins)
                Section { Text(verbatim: String(format: L("Cost: %@ per 100 g"), Money.text((yarn.costPerGram * 100).rounded(toPlaces: 2), store.business.currencyCode))).foregroundStyle(.secondary) }
            }
            .navigationTitle(yarn.name.isEmpty ? L("New yarn") : yarn.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save") { store.upsert(yarn); dismiss() }.bold().disabled(yarn.name.isEmpty) }
            }
        }
    }
    private func row(_ t: LocalizedStringKey, _ v: Binding<Double>) -> some View {
        HStack { Text(t); Spacer(); TextField("0", value: v, format: .number).keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(width: 90) }
    }
}
