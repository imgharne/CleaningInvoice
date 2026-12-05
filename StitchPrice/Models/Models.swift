import Foundation
import SwiftUI

// MARK: - Business & pricing

struct Business: Codable, Equatable {
    var name = ""
    var phone = ""
    var email = ""
    var address = ""
    var website = ""
    var logo: Data?
    var currencyCode = Locale.current.currency?.identifier ?? "USD"
    var taxRate: Double = 0              // percent
    var paymentInstructions = ""         // Zelle, Venmo, cash, check…
    var terms = ""                       // cancellation policy etc.
    var dueDays = 7
    var templateColor = 0                // index into DocTemplate.colors
    var nextEstimate = 1001
    var nextInvoice = 1001
}

enum Frequency: String, Codable, CaseIterable, Identifiable {
    case once, weekly, biweekly, monthly
    var id: String { rawValue }
    var title: String {
        switch self { case .once: return L("One time"); case .weekly: return L("Weekly"); case .biweekly: return L("Every 2 weeks"); case .monthly: return L("Monthly") }
    }
    var days: Int { switch self { case .once: return 0; case .weekly: return 7; case .biweekly: return 14; case .monthly: return 30 } }
}

// MARK: - Pricing settings

struct PriceSettings: Codable, Equatable {
    var hourlyRate: Double = 12          // what your time is worth
    var profitPercent: Double = 20       // added on top of cost → retail price
    var wholesalePercent: Double = 60    // shops pay this % of retail
    var etsyPercent: Double = 9.5        // 6.5% transaction + 3% payment processing
    var etsyFixed: Double = 0.45         // $0.20 listing + $0.25 payment
    var defaultPackaging: Double = 0.5   // tag, bag, label
}

enum ItemCategory: String, Codable, CaseIterable, Identifiable {
    case amigurumi, wearable, bag, blanket, home, accessory, baby, other
    var id: String { rawValue }
    var title: String {
        switch self {
        case .amigurumi: return L("Amigurumi")
        case .wearable: return L("Clothing")
        case .bag: return L("Bags")
        case .blanket: return L("Blankets")
        case .home: return L("Home decor")
        case .accessory: return L("Accessories")
        case .baby: return L("Baby")
        case .other: return L("Other")
        }
    }
    var icon: String {
        switch self {
        case .amigurumi: return "teddybear.fill"
        case .wearable: return "tshirt.fill"
        case .bag: return "handbag.fill"
        case .blanket: return "square.grid.3x3.fill"
        case .home: return "house.fill"
        case .accessory: return "sparkles"
        case .baby: return "figure.and.child.holdinghands"
        case .other: return "circle.hexagongrid.fill"
        }
    }
}

/// A yarn in the stash.
struct Yarn: Codable, Identifiable, Hashable {
    var id = UUID()
    var name = ""
    var color = ""
    var weight = "Worsted"
    var gramsPerSkein: Double = 100
    var yardsPerSkein: Double = 200
    var pricePerSkein: Double = 6
    var skeins: Double = 1
    var costPerGram: Double { gramsPerSkein > 0 ? pricePerSkein / gramsPerSkein : 0 }
    var label: String { color.isEmpty ? name : "\(name) · \(color)" }
}

struct YarnUse: Codable, Identifiable, Hashable {
    var id = UUID()
    var yarnID: UUID?
    var name = ""            // when not from the stash
    var grams: Double = 50
    var costPerGram: Double = 0.06
}

struct Extra: Codable, Identifiable, Hashable {
    var id = UUID()
    var name: String
    var cost: Double
}

struct PriceBreakdown {
    var materials: Double
    var labor: Double
    var cost: Double { materials + labor }
    var wholesale: Double
    var retail: Double
    var etsy: Double
    var profitPerHour: Double
}

/// Something you make and sell.
struct Item: Codable, Identifiable, Hashable {
    var id = UUID()
    var name = ""
    var category: ItemCategory = .amigurumi
    var photo: Data?
    var yarns: [YarnUse] = [YarnUse()]
    var extras: [Extra] = []
    var minutes: Double = 120
    var customPrice: Double?          // your own price (nil = suggested retail)
    var stock = 0
    var notes = ""
    var created = Date()

    func materials(_ s: PriceSettings) -> Double {
        yarns.reduce(0) { $0 + $1.grams * $1.costPerGram } + extras.reduce(0) { $0 + $1.cost } + s.defaultPackaging
    }
    func breakdown(_ s: PriceSettings) -> PriceBreakdown {
        let m = materials(s), l = minutes / 60 * s.hourlyRate
        let retail = ((m + l) * (1 + s.profitPercent / 100)).roundedPrice
        let wholesale = (retail * s.wholesalePercent / 100).roundedPrice
        let sell = customPrice ?? retail
        let etsy = ((sell + s.etsyFixed) / max(0.01, 1 - s.etsyPercent / 100)).roundedPrice
        let hours = max(minutes / 60, 0.01)
        return PriceBreakdown(materials: m, labor: l, wholesale: wholesale, retail: retail, etsy: etsy, profitPerHour: (sell - m) / hours)
    }
    func price(_ s: PriceSettings) -> Double { customPrice ?? breakdown(s).retail }
}

enum Channel: String, Codable, CaseIterable, Identifiable {
    case market, etsy, instagram, tiktok, commission, other
    var id: String { rawValue }
    var title: String {
        switch self {
        case .market: return L("Craft market"); case .etsy: return "Etsy"; case .instagram: return "Instagram"
        case .tiktok: return "TikTok"; case .commission: return L("Commission"); case .other: return L("Other")
        }
    }
    var icon: String {
        switch self {
        case .market: return "tent.fill"; case .etsy: return "bag.fill"; case .instagram: return "camera.fill"
        case .tiktok: return "music.note"; case .commission: return "hand.raised.fill"; case .other: return "ellipsis.circle.fill"
        }
    }
}

struct Sale: Codable, Identifiable, Hashable {
    var id = UUID()
    var date = Date()
    var itemID: UUID?
    var name = ""
    var qty = 1
    var price: Double = 0          // per unit
    var cost: Double = 0           // materials per unit
    var fees: Double = 0
    var channel: Channel = .market
    var total: Double { Double(qty) * price }
    var profit: Double { total - Double(qty) * cost - fees }
}

extension Double {
    /// Price-friendly rounding: whole dollars, ending in 0 or 5 above $20.
    var roundedPrice: Double {
        if self < 20 { return (self).rounded(.up) }
        return (self / 5).rounded(.up) * 5
    }
}

// MARK: - Clients & documents

struct Client: Codable, Identifiable, Hashable {
    var id = UUID()
    var name = ""
    var phone = ""
    var email = ""
    var address = ""
    var notes = ""                 // sizes, colors, allergies…
    var frequency: Frequency = .once
    var created = Date()
}

struct LineItem: Codable, Identifiable, Hashable {
    var id = UUID()
    var name: String
    var detail: String = ""
    var qty: Double = 1
    var price: Double
    var total: Double { qty * price }
}

enum DocKind: String, Codable { case estimate, invoice
    var title: String { self == .estimate ? L("Quote") : L("Invoice") }
}

enum DocStatus: String, Codable, CaseIterable {
    case draft, sent, accepted, paid, declined
    var title: String {
        switch self { case .draft: return L("Draft"); case .sent: return L("Sent"); case .accepted: return L("Accepted"); case .paid: return L("Paid"); case .declined: return L("Declined") }
    }
    var color: Color {
        switch self { case .draft: return .gray; case .sent: return .orange; case .accepted: return .blue; case .paid: return .green; case .declined: return .red }
    }
}

struct Document: Codable, Identifiable, Hashable {
    var id = UUID()
    var kind: DocKind
    var number: Int
    var date = Date()
    var dueDate: Date?
    var serviceDate: Date?         // due / delivery date
    var clientID: UUID?
    var items: [LineItem] = []
    var discountPercent: Double = 0
    var taxRate: Double = 0
    var notes = ""
    var status: DocStatus = .draft
    var photos: [Data] = []
    var frequency: Frequency = .once
    var paidDate: Date?
    var fromEstimate: UUID?
    var deposit: Double = 0
    var progress: OrderStage = .queued

    var subtotal: Double { items.reduce(0) { $0 + $1.total } }
    var discount: Double { (subtotal * discountPercent / 100).rounded(toPlaces: 2) }
    var tax: Double { ((subtotal - discount) * taxRate / 100).rounded(toPlaces: 2) }
    var total: Double { subtotal - discount + tax }
    var balance: Double { max(0, total - deposit) }
    var numberText: String { (kind == .estimate ? "Q-" : "INV-") + String(number) }
    var isOverdue: Bool { kind == .invoice && status != .paid && (dueDate ?? .distantFuture) < Date() }
}

extension Double {
    func rounded(toPlaces p: Int) -> Double { let m = pow(10, Double(p)); return (self * m).rounded() / m }
}

enum Money {
    static func text(_ v: Double, _ code: String) -> String {
        v.formatted(.currency(code: code).precision(.fractionLength(v.rounded() == v ? 0 : 2)))
    }
}

/// Where a commission stands in your queue.
enum OrderStage: String, Codable, CaseIterable, Identifiable {
    case queued, making, ready, delivered
    var id: String { rawValue }
    var title: String { switch self { case .queued: return L("In queue"); case .making: return L("Making"); case .ready: return L("Ready"); case .delivered: return L("Delivered") } }
    var icon: String { switch self { case .queued: return "tray.full.fill"; case .making: return "hands.sparkles.fill"; case .ready: return "shippingbox.fill"; case .delivered: return "checkmark.circle.fill" } }
}
