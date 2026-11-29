import SwiftUI
import PhotosUI

struct DocumentEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var store: BizStore
    @EnvironmentObject var gate: Gate
    @State var doc: Document
    let saved: (Document) -> Void
    @State private var newClient = false
    @State private var photoItems: [PhotosPickerItem] = []
    @State private var showPhotos = false

    private var cur: String { store.business.currencyCode }
    private var isNew: Bool { !store.documents.contains { $0.id == doc.id } }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Client", selection: $doc.clientID) {
                        Text("No client").tag(UUID?.none)
                        ForEach(store.clients) { Text($0.name).tag(UUID?.some($0.id)) }
                    }
                    Button { gate.require(.client) { newClient = true } } label: { Label("New client", systemImage: "person.badge.plus") }
                }
                Section {
                    HStack { Text(verbatim: doc.kind.title); Spacer(); Text(verbatim: doc.numberText).foregroundStyle(.secondary) }
                    DatePicker("Date", selection: $doc.date, displayedComponents: .date)
                    DatePicker("Service date", selection: Binding(get: { doc.serviceDate ?? Date() }, set: { doc.serviceDate = $0 }), displayedComponents: [.date, .hourAndMinute])
                    if doc.kind == .invoice {
                        DatePicker("Due date", selection: Binding(get: { doc.dueDate ?? Date() }, set: { doc.dueDate = $0 }), displayedComponents: .date)
                    }
                    Picker("Repeats", selection: $doc.frequency) { ForEach(Frequency.allCases) { Text(verbatim: $0.title).tag($0) } }
                }
                Section("Services") {
                    ForEach($doc.items) { $it in
                        VStack(alignment: .leading, spacing: 6) {
                            TextField("Service", text: $it.name).font(.headline)
                            TextField("Details (optional)", text: $it.detail).font(.caption).foregroundStyle(.secondary)
                            HStack {
                                Text("Qty").font(.caption).foregroundStyle(.secondary)
                                TextField("1", value: $it.qty, format: .number).keyboardType(.decimalPad).frame(width: 50)
                                Spacer()
                                TextField("0", value: $it.price, format: .currency(code: cur)).keyboardType(.decimalPad).multilineTextAlignment(.trailing)
                            }
                        }
                    }
                    .onDelete { doc.items.remove(atOffsets: $0) }
                    Menu {
                        Button { doc.items.append(LineItem(name: "", price: 0)) } label: { Label("Custom line", systemImage: "square.and.pencil") }
                        ForEach(store.pricing.addOns) { a in Button("\(a.name) · \(Money.text(a.price, cur))") { doc.items.append(LineItem(name: a.name, price: a.price)) } }
                    } label: { Label("Add a service", systemImage: "plus.circle.fill") }
                }
                Section {
                    HStack { Text("Discount %"); Spacer(); TextField("0", value: $doc.discountPercent, format: .number).keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(width: 70) }
                    HStack { Text("Tax %"); Spacer(); TextField("0", value: $doc.taxRate, format: .number).keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(width: 70) }
                    HStack { Text("Total").bold(); Spacer(); Text(verbatim: Money.text(doc.total, cur)).font(.title3.bold()).foregroundStyle(Theme.primary) }
                }
                Section("Notes") {
                    TextField("Notes for the client (optional)", text: $doc.notes, axis: .vertical).lineLimit(2...6)
                }
                Section {
                    if !doc.photos.isEmpty {
                        ScrollView(.horizontal) {
                            HStack {
                                ForEach(Array(doc.photos.enumerated()), id: \.offset) { i, p in
                                    if let img = UIImage(data: p) {
                                        Image(uiImage: img).resizable().scaledToFill().frame(width: 72, height: 72).clipShape(RoundedRectangle(cornerRadius: 10))
                                            .overlay(alignment: .topTrailing) {
                                                Button { doc.photos.remove(at: i) } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(.white, .black.opacity(0.6)) }.padding(2)
                                            }
                                    }
                                }
                            }
                        }
                    }
                    Button { gate.require(.photos) { showPhotos = true } } label: {
                        HStack { Label("Before & after photos", systemImage: "camera.fill"); Spacer(); if !gate.isUnlocked(.photos) { PremiumBadge() } }
                    }
                }
            }
            .navigationTitle(isNew ? (doc.kind == .estimate ? L("New quote") : L("New invoice")) : L("Edit"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }.bold().disabled(doc.items.isEmpty)
                }
            }
            .photosPicker(isPresented: $showPhotos, selection: $photoItems, maxSelectionCount: 8, matching: .images)
            .onChange(of: photoItems) { _, items in
                Task {
                    for it in items {
                        if let data = try? await it.loadTransferable(type: Data.self), let img = UIImage(data: data),
                           let small = img.preparingThumbnail(of: CGSize(width: 900, height: 900 * img.size.height / max(img.size.width, 1)))?.jpegData(compressionQuality: 0.7) {
                            doc.photos.append(small)
                        }
                    }
                    photoItems = []
                }
            }
            .sheet(isPresented: $newClient) { ClientEditorView(client: Client()) { c in doc.clientID = c.id; if doc.frequency == .once { doc.frequency = c.frequency } } }
        }
        .gateSheetHost("editor")
    }

    private func save() {
        doc.items.removeAll { $0.name.trimmingCharacters(in: .whitespaces).isEmpty && $0.price == 0 }
        store.upsert(doc)
        saved(doc)
    }
}
