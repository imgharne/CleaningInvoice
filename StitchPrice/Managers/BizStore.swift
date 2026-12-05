import Foundation
import Combine

/// All business data, stored as one JSON file on the device.
@MainActor
final class BizStore: ObservableObject {
    static let shared = BizStore()

    @Published var business = Business() { didSet { save() } }
    @Published var settings = PriceSettings() { didSet { save() } }
    @Published private(set) var items: [Item] = []
    @Published private(set) var yarns: [Yarn] = []
    @Published private(set) var sales: [Sale] = []
    /// Item currently being timed, and since when.
    @Published var timing: UUID? { didSet { UserDefaults.standard.set(timing?.uuidString, forKey: "timing") } }
    @Published var timingStart: Date? { didSet { UserDefaults.standard.set(timingStart, forKey: "timingStart") } }
    @Published private(set) var clients: [Client] = []
    @Published private(set) var documents: [Document] = []
    @Published private(set) var bonusDocuments = 0

    private struct Snapshot: Codable {
        var business: Business; var settings: PriceSettings; var clients: [Client]; var documents: [Document]; var bonus: Int
        var items: [Item]; var yarns: [Yarn]; var sales: [Sale]
    }
    private let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("business.json")
    private var loading = false

    private init() {
        loading = true
        if let data = try? Data(contentsOf: url), let s = try? JSONDecoder().decode(Snapshot.self, from: data) {
            business = s.business; settings = s.settings; clients = s.clients; documents = s.documents; bonusDocuments = s.bonus
            items = s.items; yarns = s.yarns; sales = s.sales
        }
        if let t = UserDefaults.standard.string(forKey: "timing") { timing = UUID(uuidString: t) }
        timingStart = UserDefaults.standard.object(forKey: "timingStart") as? Date
        loading = false
    }

    private func save() {
        guard !loading else { return }
        let s = Snapshot(business: business, settings: settings, clients: clients, documents: documents, bonus: bonusDocuments,
                         items: items, yarns: yarns, sales: sales)
        if let data = try? JSONEncoder().encode(s) { try? data.write(to: url, options: .atomic) }
    }

    // MARK: Limits
    var freeLeft: Int { max(0, AppConfig.freeDocuments + bonusDocuments - documents.count) }
    func grantBonusDocument() { bonusDocuments += 1; save() }

    // MARK: Items
    func item(_ id: UUID?) -> Item? { items.first { $0.id == id } }
    func upsert(_ x: Item) {
        if let i = items.firstIndex(where: { $0.id == x.id }) { items[i] = x } else { items.insert(x, at: 0) }
        save()
    }
    func delete(_ x: Item) { items.removeAll { $0.id == x.id }; save() }
    func adjustStock(_ x: Item, _ d: Int) {
        guard let i = items.firstIndex(where: { $0.id == x.id }) else { return }
        items[i].stock = max(0, items[i].stock + d); save()
    }

    // MARK: Timer
    func startTimer(_ x: Item) { stopTimer(); timing = x.id; timingStart = Date() }
    func stopTimer() {
        guard let id = timing, let start = timingStart, let i = items.firstIndex(where: { $0.id == id }) else { timing = nil; timingStart = nil; return }
        let mins = Date().timeIntervalSince(start) / 60
        // Average with the old estimate once real time is logged.
        items[i].minutes = items[i].minutes > 0 ? ((items[i].minutes + mins) / 2).rounded() : mins.rounded()
        timing = nil; timingStart = nil; save()
    }

    // MARK: Yarn stash
    func yarn(_ id: UUID?) -> Yarn? { yarns.first { $0.id == id } }
    func upsert(_ y: Yarn) {
        if let i = yarns.firstIndex(where: { $0.id == y.id }) { yarns[i] = y } else { yarns.insert(y, at: 0) }
        // keep yarn costs in items up to date
        for i in items.indices { for j in items[i].yarns.indices where items[i].yarns[j].yarnID == y.id { items[i].yarns[j].costPerGram = y.costPerGram; items[i].yarns[j].name = y.label } }
        save()
    }
    func delete(_ y: Yarn) { yarns.removeAll { $0.id == y.id }; save() }

    // MARK: Sales
    func sell(_ x: Item, qty: Int = 1, price: Double? = nil, channel: Channel) {
        let p = price ?? x.price(settings)
        let fees = channel == .etsy ? (p * Double(qty) * settings.etsyPercent / 100 + settings.etsyFixed) : 0
        sales.insert(Sale(itemID: x.id, name: x.name, qty: qty, price: p, cost: x.materials(settings), fees: fees.rounded(toPlaces: 2), channel: channel), at: 0)
        if let i = items.firstIndex(where: { $0.id == x.id }) { items[i].stock = max(0, items[i].stock - qty) }
        save()
    }
    func add(_ s: Sale) { sales.insert(s, at: 0); save() }
    func delete(_ s: Sale) {
        sales.removeAll { $0.id == s.id }
        if let id = s.itemID, let i = items.firstIndex(where: { $0.id == id }) { items[i].stock += s.qty }
        save()
    }
    func sales(in range: ClosedRange<Date>) -> [Sale] { sales.filter { range.contains($0.date) } }
    func monthRange(_ d: Date = Date()) -> ClosedRange<Date> {
        let c = Calendar.current; let s = c.dateInterval(of: .month, for: d)!; return s.start...s.end
    }
    var todaySales: [Sale] { sales.filter { Calendar.current.isDateInToday($0.date) } }
    func revenue(_ list: [Sale]) -> Double { list.reduce(0) { $0 + $1.total } }
    func profit(_ list: [Sale]) -> Double { list.reduce(0) { $0 + $1.profit } }
    /// Best sellers: (name, units, revenue)
    func bestSellers(_ list: [Sale]) -> [(String, Int, Double)] {
        Dictionary(grouping: list, by: \.name).map { ($0.key, $0.value.reduce(0) { $0 + $1.qty }, $0.value.reduce(0) { $0 + $1.total }) }
            .sorted { $0.2 > $1.2 }
    }
    func byChannel(_ list: [Sale]) -> [(Channel, Double)] {
        Dictionary(grouping: list, by: \.channel).map { ($0.key, $0.value.reduce(0) { $0 + $1.total }) }.sorted { $0.1 > $1.1 }
    }
    /// Revenue per month, last n months (oldest first).
    func monthly(_ n: Int = 6) -> [(Date, Double)] {
        let c = Calendar.current
        return (0..<n).reversed().map { k in
            let d = c.date(byAdding: .month, value: -k, to: Date())!
            return (c.dateInterval(of: .month, for: d)!.start, revenue(sales(in: monthRange(d))))
        }
    }
    var openOrders: [Document] { documents.filter { $0.kind == .invoice && $0.progress != .delivered } .sorted { ($0.serviceDate ?? .distantFuture) < ($1.serviceDate ?? .distantFuture) } }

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
        business = Business(name: "Hooked by Maya", phone: "(615) 555-0193", email: "hello@hookedbymaya.com", address: "Nashville, TN",
                            website: "etsy.com/shop/hookedbymaya", currencyCode: "USD", taxRate: 0,
                            paymentInstructions: "Venmo @hookedbymaya · PayPal · Cash", terms: "50% deposit to start. Handmade items may vary slightly.", dueDays: 7)
        settings = PriceSettings()
        let ys: [(String, String, String, Double, Double, Double, Double)] = [
            ("Bernat Blanket", "Vintage White", "Super Bulky", 300, 220, 9.99, 4), ("Lion Brand Pound of Love", "Pastel Pink", "Worsted", 454, 1020, 14.99, 2),
            ("Red Heart Super Saver", "Black", "Worsted", 198, 364, 4.99, 3), ("Paintbox Cotton DK", "Sage", "DK", 50, 137, 3.49, 6),
            ("Hobbii Velvet", "Lavender", "Bulky", 100, 131, 4.20, 5)]
        yarns = ys.map { Yarn(name: $0.0, color: $0.1, weight: $0.2, gramsPerSkein: $0.3, yardsPerSkein: $0.4, pricePerSkein: $0.5, skeins: $0.6) }
        func use(_ i: Int, _ g: Double) -> YarnUse { YarnUse(yarnID: yarns[i].id, name: yarns[i].label, grams: g, costPerGram: yarns[i].costPerGram) }
        items = [
            Item(name: "Bunny Plush", category: .amigurumi, yarns: [use(4, 120), use(1, 20)], extras: [Extra(name: L("Safety eyes"), cost: 0.40), Extra(name: L("Stuffing"), cost: 1.20)], minutes: 240, stock: 4),
            Item(name: "Sunflower Tote Bag", category: .bag, yarns: [use(3, 200)], extras: [Extra(name: L("Lining"), cost: 3)], minutes: 360, stock: 2),
            Item(name: "Chunky Baby Blanket", category: .blanket, yarns: [use(0, 900)], minutes: 420, stock: 1),
            Item(name: "Granny Square Cardigan", category: .wearable, yarns: [use(1, 600), use(2, 150)], extras: [Extra(name: L("Buttons"), cost: 2.50)], minutes: 960, stock: 0),
            Item(name: "Mini Octopus Keychain", category: .accessory, yarns: [use(4, 15)], extras: [Extra(name: L("Keyring"), cost: 0.35)], minutes: 35, stock: 18),
            Item(name: "Bucket Hat", category: .wearable, yarns: [use(3, 120)], minutes: 150, stock: 3),
        ]
        let cal = Calendar.current
        var ss: [Sale] = []
        let plan: [(Int, Int, Channel, Int)] = [(4, 0, .market, 3), (0, 0, .market, 1), (5, 0, .market, 1), (1, 1, .etsy, 1), (0, 2, .etsy, 1), (4, 3, .market, 4),
                                                 (2, 6, .commission, 1), (0, 9, .tiktok, 2), (5, 12, .instagram, 1), (4, 15, .market, 6), (1, 20, .etsy, 1),
                                                 (0, 35, .market, 2), (4, 38, .market, 5), (3, 44, .commission, 1), (2, 60, .etsy, 1), (0, 70, .market, 3), (4, 95, .market, 8), (5, 120, .etsy, 2)]
        for p in plan {
            let it = items[p.0]; let price = it.price(settings)
            ss.append(Sale(date: cal.date(byAdding: .day, value: -p.1, to: Date())!, itemID: it.id, name: it.name, qty: p.3, price: price,
                           cost: it.materials(settings), fees: p.2 == .etsy ? (price * Double(p.3) * 0.095 + 0.45).rounded(toPlaces: 2) : 0, channel: p.2))
        }
        sales = ss
        clients = [Client(name: "Jessica Miller", phone: "(615) 555-0121", email: "jess.miller@mail.com", notes: "Wants pastel colors, size M"),
                   Client(name: "Ashley Wilson", phone: "(615) 555-0177", email: "ashleyw@mail.com", notes: "Baby shower gift, due mid month"),
                   Client(name: "Taylor Moore", email: "taylor.moore@mail.com", notes: "Loves sunflowers")]
        func d(_ k: Int) -> Date { cal.date(byAdding: .day, value: k, to: Date())! }
        var docs: [Document] = []
        let specs: [(DocKind, Int, Int, DocStatus, String, Double, Int, OrderStage, Double)] = [
            (.invoice, 1006, 0, .sent, "Granny Square Cardigan · custom colors", 185, 9, .making, 90),
            (.invoice, 1005, 1, .sent, "Chunky Baby Blanket · name embroidered", 140, 12, .queued, 70),
            (.estimate, 1004, 2, .sent, "Sunflower Tote Bag × 6 (bridesmaids)", 330, 21, .queued, 0),
            (.invoice, 1004, 2, .paid, "Bunny Plush × 2", 90, -3, .delivered, 45),
        ]
        for s in specs {
            var x = Document(kind: s.0, number: s.1)
            x.clientID = clients[s.2].id; x.date = d(-4); x.serviceDate = d(s.6)
            x.items = [LineItem(name: s.4, detail: "", qty: 1, price: s.5)]
            x.status = s.3; x.progress = s.7; x.deposit = s.8
            x.dueDate = s.0 == .invoice ? d(s.6) : nil
            if s.3 == .paid { x.paidDate = d(-3) }
            docs.append(x)
        }
        documents = docs
        business.nextEstimate = 1005; business.nextInvoice = 1007
        loading = false
        save()
    }
}
