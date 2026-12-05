import SwiftUI
import PDFKit

/// PDF preview + actions: send, mark paid, convert to invoice, repeat.
struct DocumentDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var store: BizStore
    @EnvironmentObject var gate: Gate
    let docID: UUID
    let edit: (Document) -> Void
    @State private var confirmDelete = false

    private var doc: Document? { store.documents.first { $0.id == docID } }

    var body: some View {
        NavigationStack {
            Group {
                if let doc {
                    let url = PDFMaker.file(doc, business: store.business, client: store.client(doc.clientID), watermark: !gate.isPremium)
                    VStack(spacing: 0) {
                        PDFPreview(url: url).background(Color(white: 0.9))
                        actions(doc, url)
                    }
                } else {
                    Text("Deleted").foregroundStyle(.secondary)
                }
            }
            .navigationTitle(doc?.numberText ?? "")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } }
                if let doc {
                    ToolbarItem(placement: .primaryAction) {
                        Menu {
                            Button { edit(doc) } label: { Label("Edit", systemImage: "pencil") }
                            Button { gate.require(.document) { store.upsert(duplicate(doc)) } } label: { Label("Duplicate", systemImage: "plus.square.on.square") }
                            Button(role: .destructive) { confirmDelete = true } label: { Label("Delete", systemImage: "trash") }
                        } label: { Image(systemName: "ellipsis.circle") }
                    }
                }
            }
            .confirmationDialog("Delete this document?", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("Delete", role: .destructive) { if let doc { store.delete(doc) }; dismiss() }
            }
        }
        .gateSheetHost("detail")
    }

    private func duplicate(_ d: Document) -> Document {
        var x = store.newDocument(d.kind); x.clientID = d.clientID; x.items = d.items; x.discountPercent = d.discountPercent
        x.taxRate = d.taxRate; x.notes = d.notes; return x
    }

    @ViewBuilder private func actions(_ doc: Document, _ url: URL) -> some View {
        VStack(spacing: 10) {
            HStack {
                StatusPill(status: doc.isOverdue ? nil : doc.status)
                Spacer()
                Text(verbatim: Money.text(doc.total, store.business.currencyCode)).font(.title3.bold()).foregroundStyle(Theme.ink)
            }
            ShareLink(item: url, subject: Text(verbatim: "\(doc.kind.title) \(doc.numberText)"),
                      message: Text(verbatim: shareMessage(doc))) {
                Label(doc.kind == .estimate ? "Send quote" : "Send invoice", systemImage: "paperplane.fill")
                    .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 14)
                    .background(Theme.gradient).foregroundStyle(.white).clipShape(Capsule())
            }
            .simultaneousGesture(TapGesture().onEnded { if doc.status == .draft { store.setStatus(doc, .sent) } })
            HStack(spacing: 10) {
                if doc.kind == .estimate {
                    small("Accepted", "hand.thumbsup.fill", .blue) {
                        store.setStatus(doc, .accepted)
                        gate.require(.document) { let inv = store.invoice(from: doc); store.upsert(inv); edit(inv) }
                    }
                    small("Declined", "hand.thumbsdown.fill", .red) { store.setStatus(doc, .declined) }
                } else {
                    if doc.status != .paid { small("Mark paid", "checkmark.circle.fill", .green) { store.setStatus(doc, .paid) } }
                    if doc.progress != .delivered, let next = OrderStage.allCases.first(where: { s in OrderStage.allCases.firstIndex(of: s)! > OrderStage.allCases.firstIndex(of: doc.progress)! }) {
                        small(LocalizedStringKey(next.title), next.icon, Theme.primary) { var x = doc; x.progress = next; store.upsert(x) }
                    }
                }
            }
            if !gate.isPremium {
                Button { gate.showPaywall = true } label: {
                    Text("Remove the \"Created with Stitch Price\" footer").font(.caption).foregroundStyle(Theme.primary)
                }
            }
        }
        .padding(16)
        .background(.bar)
    }

    private func small(_ t: LocalizedStringKey, _ icon: String, _ c: Color, _ a: @escaping () -> Void) -> some View {
        Button(action: a) {
            Label(t, systemImage: icon).font(.subheadline.bold()).frame(maxWidth: .infinity).padding(.vertical, 11)
                .background(c.opacity(0.12)).foregroundStyle(c).clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    private func shareMessage(_ d: Document) -> String {
        let name = store.client(d.clientID)?.name.components(separatedBy: " ").first ?? ""
        let biz = store.business.name
        let total = Money.text(d.total, store.business.currencyCode)
        return d.kind == .estimate
            ? String(format: L("Hi %@, here is your quote (%@). Let me know if you'd like me to make it! – %@"), name, total, biz)
            : String(format: L("Hi %@, here is your invoice for %@. Thank you! – %@"), name, total, biz)
    }
}

struct PDFPreview: UIViewRepresentable {
    let url: URL
    func makeUIView(context: Context) -> PDFView {
        let v = PDFView(); v.autoScales = true; v.displayMode = .singlePageContinuous; v.backgroundColor = UIColor(white: 0.92, alpha: 1)
        v.document = PDFDocument(url: url); return v
    }
    func updateUIView(_ v: PDFView, context: Context) { v.document = PDFDocument(url: url) }
}
