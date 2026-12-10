import Foundation
import Combine

/// All business data, stored as one JSON file on the device.
@MainActor
final class BizStore: ObservableObject {
    static let shared = BizStore()

    @Published var business = Business() { didSet { save() } }
    @Published var pricing = Pricing() { didSet { save() } }
    @Published private(set) var clients: [Client] = []
    @Published private(set) var documents: [Document] = []
    @Published private(set) var bonusDocuments = 0

    private struct Snapshot: Codable {
        var business: Business; var pricing: Pricing; var clients: [Client]; var documents: [Document]; var bonus: Int
    }
    private let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("business.json")
    private var loading = false

    private init() {
        loading = true
        if let data = try? Data(contentsOf: url), let s = try? JSONDecoder().decode(Snapshot.self, from: data) {
            business = s.business; pricing = s.pricing; clients = s.clients; documents = s.documents; bonusDocuments = s.bonus
        }
        loading = false
    }

    /// Permanently erases everything this app stored on the device (business profile, logo, prices, clients, documents, exported PDFs).
    func deleteAllData() {
        loading = true
        business = Business(); pricing = Pricing(); clients = []; documents = []; bonusDocuments = 0
        loading = false
        try? FileManager.default.removeItem(at: url)
        let tmp = FileManager.default.temporaryDirectory
        (try? FileManager.default.contentsOfDirectory(at: tmp, includingPropertiesForKeys: nil))?.forEach { try? FileManager.default.removeItem(at: $0) }
        if let id = Bundle.main.bundleIdentifier { UserDefaults.standard.removePersistentDomain(forName: id) }
        UserDefaults.standard.set(false, forKey: "hasCompletedOnboarding")
    }

    private func save() {
        guard !loading else { return }
        let s = Snapshot(business: business, pricing: pricing, clients: clients, documents: documents, bonus: bonusDocuments)
        if let data = try? JSONEncoder().encode(s) { try? data.write(to: url, options: .atomic) }
    }

    // MARK: Limits
    var freeLeft: Int { max(0, AppConfig.freeDocuments + bonusDocuments - documents.count) }
    func grantBonusDocument() { bonusDocuments += 1; save() }

    // MARK: Clients
    func client(_ id: UUID?) -> Client? { clients.first { $0.id == id } }
    func upsert(_ c: Client) {
        if let i = clients.firstIndex(where: { $0.id == c.id }) { clients[i] = c } else { clients.insert(c, at: 0) }
        save()
    }
    func delete(_ c: Client) { clients.removeAll { $0.id == c.id }; save() }
    func documents(for c: Client) -> [Document] { documents.filter { $0.clientID == c.id } }

    // MARK: Documents
    func newDocument(_ kind: DocKind) -> Document {
        var d = Document(kind: kind, number: kind == .estimate ? business.nextEstimate : business.nextInvoice)
        d.taxRate = business.taxRate
        if kind == .invoice { d.dueDate = Calendar.current.date(byAdding: .day, value: business.dueDays, to: Date()) }
        return d
    }
    func upsert(_ d: Document) {
        if let i = documents.firstIndex(where: { $0.id == d.id }) {
            documents[i] = d
        } else {
            documents.insert(d, at: 0)
            if d.kind == .estimate { business.nextEstimate = max(business.nextEstimate, d.number + 1) } else { business.nextInvoice = max(business.nextInvoice, d.number + 1) }
        }
        save()
    }
    func delete(_ d: Document) { documents.removeAll { $0.id == d.id }; save() }
    func setStatus(_ d: Document, _ s: DocStatus) {
        guard var x = documents.first(where: { $0.id == d.id }) else { return }
        x.status = s; if s == .paid { x.paidDate = Date() }
        upsert(x)
    }

    /// Turn an accepted estimate into an invoice.
    func invoice(from est: Document) -> Document {
        var inv = newDocument(.invoice)
        inv.clientID = est.clientID; inv.items = est.items; inv.discountPercent = est.discountPercent
        inv.taxRate = est.taxRate; inv.notes = est.notes; inv.frequency = est.frequency; inv.serviceDate = est.serviceDate
        inv.fromEstimate = est.id
        return inv
    }
    /// Next invoice for a recurring client (Premium).
    func nextRecurring(after d: Document) -> Document {
        var inv = newDocument(.invoice)
        inv.clientID = d.clientID; inv.items = d.items; inv.discountPercent = d.discountPercent; inv.taxRate = d.taxRate
        inv.notes = d.notes; inv.frequency = d.frequency
        inv.serviceDate = Calendar.current.date(byAdding: .day, value: max(d.frequency.days, 7), to: d.serviceDate ?? d.date)
        return inv
    }

    // MARK: Stats
    func paid(inMonthOf date: Date) -> Double {
        documents.filter { $0.kind == .invoice && $0.status == .paid && Calendar.current.isDate($0.paidDate ?? $0.date, equalTo: date, toGranularity: .month) }
            .reduce(0) { $0 + $1.total }
    }
    var unpaid: Double { documents.filter { $0.kind == .invoice && $0.status != .paid && $0.status != .declined }.reduce(0) { $0 + $1.total } }
    var overdue: [Document] { documents.filter(\.isOverdue) }
    var openEstimates: [Document] { documents.filter { $0.kind == .estimate && ($0.status == .sent || $0.status == .draft) } }
    var winRate: Double? {
        let decided = documents.filter { $0.kind == .estimate && ($0.status == .accepted || $0.status == .declined) }
        guard !decided.isEmpty else { return nil }
        return Double(decided.filter { $0.status == .accepted }.count) / Double(decided.count)
    }
    func upcoming(days: Int = 14) -> [Document] {
        let end = Calendar.current.date(byAdding: .day, value: days, to: Date())!
        return documents.filter { ($0.serviceDate ?? .distantPast) >= Calendar.current.startOfDay(for: Date()) && ($0.serviceDate ?? .distantPast) <= end }
            .sorted { ($0.serviceDate ?? .now) < ($1.serviceDate ?? .now) }
    }

    // MARK: Demo (screenshots)
    func loadDemo() {
        loading = true
        business = Business(name: "Sparkle & Shine Cleaning", phone: "(512) 555-0148", email: "hello@sparkleshine.co", address: "Austin, TX",
                            website: "sparkleshine.co", currencyCode: "USD", taxRate: 0, paymentInstructions: "Zelle: hello@sparkleshine.co · Venmo: @sparkleshine · Cash or check",
                            terms: "Please cancel at least 24 hours before your appointment.", dueDays: 7)
        let names = [("Emily Johnson", "4102 Oak Hollow Dr"), ("Michael Brown", "88 Riverside Ln, Apt 12"), ("Sarah Davis", "1520 Maple St"),
                     ("Airbnb · Lake House", "302 Shoreline Rd"), ("Dr. Patel Dental Office", "9001 Commerce Blvd, Suite 4")]
        clients = names.enumerated().map { i, n in
            Client(name: n.0, phone: "(512) 555-01\(20 + i)", email: n.0.lowercased().replacingOccurrences(of: " ", with: ".").filter { $0.isLetter || $0 == "." } + "@mail.com",
                   address: n.1 + ", Austin, TX", notes: i == 0 ? "Gate code 4412 · Dog named Max, friendly · Key under the blue pot" : "",
                   frequency: [.biweekly, .weekly, .once, .once, .weekly][i])
        }
        let cal = Calendar.current
        func d(_ days: Int) -> Date { cal.date(byAdding: .day, value: days, to: Date())! }
        var docs: [Document] = []
        let specs: [(DocKind, Int, Int, DocStatus, Double, String, Int)] = [
            (.invoice, 1012, 0, .sent, 165, "Standard cleaning", 3), (.invoice, 1011, 1, .paid, 140, "Standard cleaning", -4),
            (.estimate, 1008, 2, .sent, 420, "Move in / move out", 5), (.invoice, 1010, 3, .paid, 185, "Airbnb turnover", -2),
            (.invoice, 1009, 4, .sent, 240, "Office / commercial", -9), (.estimate, 1007, 0, .accepted, 290, "Deep cleaning", -6),
            (.invoice, 1008, 1, .paid, 140, "Standard cleaning", -11), (.invoice, 1007, 3, .paid, 185, "Airbnb turnover", -16),
        ]
        for s in specs {
            var x = Document(kind: s.0, number: s.1)
            x.clientID = clients[s.2].id
            x.date = d(min(s.6, 0) - 1); x.serviceDate = d(s.6)
            x.items = [LineItem(name: L(s.5), detail: "3 bed · 2 bath · 1,600 sq ft", qty: 1, price: s.4 - 30), LineItem(name: L("Inside oven"), detail: "", qty: 1, price: 30)]
            x.status = s.3; x.frequency = clients[s.2].frequency
            x.dueDate = s.0 == .invoice ? cal.date(byAdding: .day, value: 7, to: x.date) : nil
            if s.3 == .paid { x.paidDate = x.serviceDate }
            docs.append(x)
        }
        documents = docs
        business.nextEstimate = 1009; business.nextInvoice = 1013
        loading = false
        save()
    }
}
