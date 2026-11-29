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

enum CleaningType: String, Codable, CaseIterable, Identifiable {
    case standard, deep, moveOut, airbnb, postConstruction, office
    var id: String { rawValue }
    var title: String {
        switch self {
        case .standard: return L("Standard cleaning")
        case .deep: return L("Deep cleaning")
        case .moveOut: return L("Move in / move out")
        case .airbnb: return L("Airbnb turnover")
        case .postConstruction: return L("Post-construction")
        case .office: return L("Office / commercial")
        }
    }
    var icon: String {
        switch self {
        case .standard: return "sparkles"
        case .deep: return "bubbles.and.sparkles.fill"
        case .moveOut: return "shippingbox.fill"
        case .airbnb: return "bed.double.fill"
        case .postConstruction: return "hammer.fill"
        case .office: return "building.2.fill"
        }
    }
}

enum Frequency: String, Codable, CaseIterable, Identifiable {
    case once, weekly, biweekly, monthly
    var id: String { rawValue }
    var title: String {
        switch self { case .once: return L("One time"); case .weekly: return L("Weekly"); case .biweekly: return L("Every 2 weeks"); case .monthly: return L("Monthly") }
    }
    var days: Int { switch self { case .once: return 0; case .weekly: return 7; case .biweekly: return 14; case .monthly: return 30 } }
}

enum Condition: String, Codable, CaseIterable, Identifiable {
    case light, average, heavy
    var id: String { rawValue }
    var title: String { switch self { case .light: return L("Light"); case .average: return L("Average"); case .heavy: return L("Very dirty") } }
}

struct AddOn: Codable, Identifiable, Hashable {
    var id = UUID()
    var name: String
    var price: Double
}

struct Pricing: Codable, Equatable {
    var base: Double = 60                  // trip / base fee
    var perBedroom: Double = 25
    var perBathroom: Double = 30
    var perSqFt: Double = 0.08             // added on top (0 = off)
    var officePerSqFt: Double = 0.12
    var minimum: Double = 100
    var multipliers: [String: Double] = [
        CleaningType.standard.rawValue: 1.0, CleaningType.deep.rawValue: 1.5, CleaningType.moveOut.rawValue: 1.8,
        CleaningType.airbnb.rawValue: 1.1, CleaningType.postConstruction.rawValue: 2.0, CleaningType.office.rawValue: 1.0,
    ]
    var conditionExtra: [String: Double] = [Condition.light.rawValue: -0.10, Condition.average.rawValue: 0, Condition.heavy.rawValue: 0.25]
    var petFee: Double = 15
    var discounts: [String: Double] = [Frequency.once.rawValue: 0, Frequency.weekly.rawValue: 15, Frequency.biweekly.rawValue: 10, Frequency.monthly.rawValue: 5]
    var addOns: [AddOn] = [
        AddOn(name: L("Inside oven"), price: 30), AddOn(name: L("Inside fridge"), price: 30),
        AddOn(name: L("Inside cabinets"), price: 40), AddOn(name: L("Interior windows"), price: 45),
        AddOn(name: L("Laundry (per load)"), price: 15), AddOn(name: L("Baseboards"), price: 25),
        AddOn(name: L("Change bed linens"), price: 10), AddOn(name: L("Balcony / patio"), price: 25),
    ]
    var hourlyRate: Double = 40            // used for the time estimate
}

// MARK: - Job (calculator input)

struct Job: Codable, Equatable {
    var type: CleaningType = .standard
    var bedrooms = 2
    var bathrooms = 2
    var sqft = 1200
    var condition: Condition = .average
    var pets = false
    var frequency: Frequency = .once
    var addOns: [UUID] = []

    /// The price breakdown as invoice lines.
    func lines(_ p: Pricing) -> [LineItem] {
        var out: [LineItem] = []
        let mult = p.multipliers[type.rawValue] ?? 1
        var main: Double
        var detail: String
        if type == .office {
            main = max(p.base, Double(sqft) * p.officePerSqFt) * mult
            detail = String(format: L("%d sq ft"), sqft)
        } else {
            main = (p.base + Double(bedrooms) * p.perBedroom + Double(bathrooms) * p.perBathroom + Double(sqft) * p.perSqFt) * mult
            detail = String(format: L("%d bed · %d bath · %d sq ft"), bedrooms, bathrooms, sqft)
        }
        main *= 1 + (p.conditionExtra[condition.rawValue] ?? 0)
        main = max(main, p.minimum)
        out.append(LineItem(name: type.title, detail: detail, qty: 1, price: main.rounded()))
        if pets { out.append(LineItem(name: L("Pet hair removal"), detail: "", qty: 1, price: p.petFee)) }
        for a in p.addOns where addOns.contains(a.id) { out.append(LineItem(name: a.name, detail: "", qty: 1, price: a.price)) }
        return out
    }
    func discountPercent(_ p: Pricing) -> Double { p.discounts[frequency.rawValue] ?? 0 }
    func hours(_ p: Pricing, total: Double) -> Double { p.hourlyRate > 0 ? total / p.hourlyRate : 0 }
}

// MARK: - Clients & documents

struct Client: Codable, Identifiable, Hashable {
    var id = UUID()
    var name = ""
    var phone = ""
    var email = ""
    var address = ""
    var notes = ""                 // gate code, pets, keys…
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
    var title: String { self == .estimate ? L("Estimate") : L("Invoice") }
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
    var serviceDate: Date?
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

    var subtotal: Double { items.reduce(0) { $0 + $1.total } }
    var discount: Double { (subtotal * discountPercent / 100).rounded(toPlaces: 2) }
    var tax: Double { ((subtotal - discount) * taxRate / 100).rounded(toPlaces: 2) }
    var total: Double { subtotal - discount + tax }
    var numberText: String { (kind == .estimate ? "EST-" : "INV-") + String(number) }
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
