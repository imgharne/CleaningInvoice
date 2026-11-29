import SwiftUI

struct ClientsView: View {
    @EnvironmentObject var store: BizStore
    @EnvironmentObject var gate: Gate
    let open: (Document) -> Void
    @State private var editing: Client?
    @State private var search = ""

    var body: some View {
        NavigationStack {
            List {
                ForEach(store.clients.filter { search.isEmpty || $0.name.localizedCaseInsensitiveContains(search) || $0.address.localizedCaseInsensitiveContains(search) }) { c in
                    NavigationLink { ClientDetailView(client: c, open: open) } label: {
                        HStack(spacing: 12) {
                            Text(verbatim: String(c.name.prefix(1)).uppercased()).font(.headline).foregroundStyle(.white)
                                .frame(width: 40, height: 40).background(Theme.gradient).clipShape(Circle())
                            VStack(alignment: .leading, spacing: 2) {
                                Text(verbatim: c.name).font(.subheadline.bold())
                                Text(verbatim: c.address.isEmpty ? c.phone : c.address).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                            }
                            Spacer()
                            if c.frequency != .once { Label(c.frequency.title, systemImage: "repeat").font(.caption2).foregroundStyle(Theme.primary) }
                        }
                    }
                }
                .onDelete { idx in idx.map { store.clients[$0] }.forEach(store.delete) }
                if store.clients.isEmpty { Text("Add your clients to quote and invoice them in seconds.").foregroundStyle(.secondary) }
            }
            .scrollContentBackground(.hidden)
            .screenBackground()
            .searchable(text: $search, prompt: "Search clients")
            .navigationTitle("Clients")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button { gate.require(.client) { editing = Client() } } label: { Image(systemName: "person.badge.plus").font(.title3) }
                }
            }
            .sheet(item: $editing) { c in ClientEditorView(client: c) { _ in } }
            .onAppear { if ProcessInfo.processInfo.arguments.contains("-newClient") { editing = store.clients.first } }
        }
    }
}

struct ClientDetailView: View {
    @EnvironmentObject var store: BizStore
    let client: Client
    let open: (Document) -> Void
    @State private var editing = false
    private var c: Client { store.client(client.id) ?? client }

    var body: some View {
        List {
            Section {
                if !c.phone.isEmpty, let u = URL(string: "tel:\(c.phone.filter { $0.isNumber || $0 == "+" })") { Link(destination: u) { Label(c.phone, systemImage: "phone.fill") } }
                if !c.phone.isEmpty, let u = URL(string: "sms:\(c.phone.filter { $0.isNumber || $0 == "+" })") { Link(destination: u) { Label("Text message", systemImage: "message.fill") } }
                if !c.email.isEmpty, let u = URL(string: "mailto:\(c.email)") { Link(destination: u) { Label(c.email, systemImage: "envelope.fill") } }
                if !c.address.isEmpty, let u = URL(string: "http://maps.apple.com/?q=\(c.address.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")") {
                    Link(destination: u) { Label(c.address, systemImage: "mappin.and.ellipse") }
                }
            }
            if !c.notes.isEmpty { Section("Home notes") { Text(verbatim: c.notes) } }
            Section("Documents") {
                let docs = store.documents(for: c)
                ForEach(docs) { d in Button { open(d) } label: { DocRow(doc: d) }.buttonStyle(.plain) }
                if docs.isEmpty { Text("No documents yet").foregroundStyle(.secondary) }
            }
        }
        .navigationTitle(c.name)
        .toolbar { Button("Edit") { editing = true } }
        .sheet(isPresented: $editing) { ClientEditorView(client: c) { _ in } }
    }
}

struct ClientEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var store: BizStore
    @State var client: Client
    let saved: (Client) -> Void

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Name", text: $client.name).textContentType(.name)
                    TextField("Phone", text: $client.phone).keyboardType(.phonePad)
                    TextField("Email", text: $client.email).keyboardType(.emailAddress).textInputAutocapitalization(.never)
                    TextField("Address", text: $client.address, axis: .vertical)
                }
                Section {
                    Picker("Cleaning schedule", selection: $client.frequency) { ForEach(Frequency.allCases) { Text(verbatim: $0.title).tag($0) } }
                }
                Section("Home notes (private)") {
                    TextField("Gate code, pets, where the key is…", text: $client.notes, axis: .vertical).lineLimit(2...5)
                }
            }
            .navigationTitle(client.name.isEmpty ? L("New client") : client.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { store.upsert(client); saved(client); dismiss() }.bold()
                        .disabled(client.name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }
}
