import SwiftUI

struct DocumentsView: View {
    @EnvironmentObject var store: BizStore
    let open: (Document) -> Void
    let newQuote: () -> Void
    let newOrder: () -> Void
    @State private var kind: DocKind = .invoice
    @State private var filter = 0      // 0 all, 1 unpaid/open, 2 paid/accepted
    @State private var search = ""

    private var list: [Document] {
        store.documents.filter { d in
            guard d.kind == kind else { return false }
            switch filter {
            case 1: if kind == .invoice { if d.progress == .delivered && d.status == .paid { return false } } else if d.status != .sent && d.status != .draft { return false }
            case 2: if kind == .invoice { if d.status != .paid { return false } } else if d.status != .accepted { return false }
            default: break
            }
            return search.isEmpty || d.clientName.localizedCaseInsensitiveContains(search) || d.numberText.localizedCaseInsensitiveContains(search)
        }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Picker("", selection: $kind) { Text("Orders").tag(DocKind.invoice); Text("Quotes").tag(DocKind.estimate) }.pickerStyle(.segmented)
                    Picker("", selection: $filter) {
                        Text("All").tag(0)
                        Text(kind == .invoice ? "Open" : "Open").tag(1)
                        Text(kind == .invoice ? "Paid" : "Won").tag(2)
                    }
                    .pickerStyle(.segmented)
                }
                .listRowBackground(Color.clear)
                Section {
                    ForEach(list) { d in Button { open(d) } label: { DocRow(doc: d) }.buttonStyle(.plain) }
                        .onDelete { idx in idx.map { list[$0] }.forEach(store.delete) }
                    if list.isEmpty {
                        Button(action: newOrder) { Label("Add your first commission", systemImage: "plus.circle.fill") }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .screenBackground()
            .searchable(text: $search, prompt: "Client or number")
            .navigationTitle("Orders")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { NavigationLink { ClientsView(open: open) } label: { Image(systemName: "person.2.fill") } }
                ToolbarItem(placement: .primaryAction) {
                    Menu {
                        Button(action: newOrder) { Label("New order", systemImage: "hand.raised.fill") }
                        Button(action: newQuote) { Label("New quote", systemImage: "doc.text.fill") }
                    } label: { Image(systemName: "plus.circle.fill").font(.title3) }
                }
            }
        }
    }
}
