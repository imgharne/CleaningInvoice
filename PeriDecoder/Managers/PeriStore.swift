import Foundation
import Combine

struct DayLog: Codable, Equatable {
    var symptoms: [String: Int] = [:]     // id → 1…3
    var period = false
    var sleepHours: Double = 7
    var mood = 3                          // 1…5
    var triggers: Set<Trigger> = []
    var note = ""
    /// Weighted symptom load 0…100.
    var load: Int { min(100, Int((Double(symptoms.values.reduce(0, +)) / 24 * 100).rounded())) }
    var isEmpty: Bool { symptoms.isEmpty && !period && triggers.isEmpty && note.isEmpty }
}

struct QuizResult: Codable, Equatable {
    var score: Int          // 0…100
    var age: Int
    var date = Date()
}

/// All local data, one JSON file.
@MainActor
final class PeriStore: ObservableObject {
    static let shared = PeriStore()

    @Published private(set) var days: [String: DayLog] = [:]
    @Published var quiz: QuizResult? { didSet { save() } }
    @Published var name = "" { didSet { save() } }

    private var url: URL { FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("peri.json") }
    private struct Snap: Codable { var days: [String: DayLog]; var quiz: QuizResult?; var name: String }
    private var loading = true

    private init() {
        if let d = try? Data(contentsOf: url), let s = try? JSONDecoder().decode(Snap.self, from: d) { days = s.days; quiz = s.quiz; name = s.name }
        loading = false
    }
    private func save() {
        guard !loading else { return }
        if let d = try? JSONEncoder().encode(Snap(days: days, quiz: quiz, name: name)) { try? d.write(to: url, options: .atomic) }
    }

    static let fmt: DateFormatter = { let f = DateFormatter(); f.calendar = Calendar(identifier: .gregorian); f.dateFormat = "yyyy-MM-dd"; return f }()
    static func key(_ d: Date) -> String { fmt.string(from: d) }
    static func date(_ k: String) -> Date { fmt.date(from: k) ?? Date() }

    func log(_ d: Date = Date()) -> DayLog { days[Self.key(d)] ?? DayLog() }
    func set(_ l: DayLog, for d: Date = Date()) { days[Self.key(d)] = l.isEmpty ? nil : l; save() }
    func toggle(_ id: String, on d: Date = Date()) {
        var l = log(d); let v = ((l.symptoms[id] ?? 0) + 1) % 4
        l.symptoms[id] = v == 0 ? nil : v; set(l, for: d)
    }

    // MARK: Stats
    /// Logs of the last n days (oldest first), including empty days.
    func range(_ n: Int) -> [(Date, DayLog?)] {
        let c = Calendar.current; let today = c.startOfDay(for: Date())
        return (0..<n).reversed().map { k in let d = c.date(byAdding: .day, value: -k, to: today)!; return (d, days[Self.key(d)]) }
    }
    var loggedDays: Int { days.count }
    var streak: Int {
        var n = 0; let c = Calendar.current; var d = c.startOfDay(for: Date())
        if days[Self.key(d)] == nil { d = c.date(byAdding: .day, value: -1, to: d)! }
        while days[Self.key(d)] != nil { n += 1; d = c.date(byAdding: .day, value: -1, to: d)! }
        return n
    }
    /// (symptom, days present, average severity) over the last n days, most frequent first.
    func top(_ n: Int = 30) -> [(Symptom, Int, Double)] {
        var count: [String: Int] = [:], sum: [String: Int] = [:]
        for (_, l) in range(n) { for (k, v) in l?.symptoms ?? [:] { count[k, default: 0] += 1; sum[k, default: 0] += v } }
        return count.compactMap { k, c in SymptomLibrary.symptom(k).map { ($0, c, Double(sum[k]!) / Double(c)) } }
            .sorted { $0.1 * 10 + Int($0.2 * 3) > $1.1 * 10 + Int($1.2 * 3) }
    }
    func avgLoad(_ n: Int, offset: Int = 0) -> Double? {
        let c = Calendar.current; let today = c.startOfDay(for: Date())
        let l = (offset..<(offset + n)).compactMap { k in days[Self.key(c.date(byAdding: .day, value: -k, to: today)!)]?.load }
        return l.isEmpty ? nil : Double(l.reduce(0, +)) / Double(l.count)
    }
    /// Period start dates (first day of each run of period days).
    var periodStarts: [Date] {
        let keys = days.filter { $0.value.period }.keys.sorted()
        var out: [Date] = []; var prev: Date?
        for k in keys {
            let d = Self.date(k)
            if let p = prev, Calendar.current.dateComponents([.day], from: p, to: d).day ?? 9 <= 2 { prev = d; continue }
            out.append(d); prev = d
        }
        return out
    }
    var cycleLengths: [Int] {
        let s = periodStarts
        return zip(s, s.dropFirst()).compactMap { Calendar.current.dateComponents([.day], from: $0, to: $1).day }
    }
    var daysSincePeriod: Int? { periodStarts.last.flatMap { Calendar.current.dateComponents([.day], from: $0, to: Date()).day } }
    /// How much each trigger changes the next-day-or-same-day symptom load (percent vs days without it).
    func triggerImpact(_ n: Int = 60) -> [(Trigger, Int, Int)] {
        let logs = range(n).compactMap { $0.1 }
        return Trigger.allCases.compactMap { t in
            let with = logs.filter { $0.triggers.contains(t) }, without = logs.filter { !$0.triggers.contains(t) }
            guard with.count >= 2, without.count >= 2 else { return nil }
            let a = Double(with.map(\.load).reduce(0, +)) / Double(with.count), b = max(1, Double(without.map(\.load).reduce(0, +)) / Double(without.count))
            return (t, Int(((a - b) / b * 100).rounded()), with.count)
        }
        .sorted { abs($0.1) > abs($1.1) }
    }
    /// Average sleep on high vs low symptom days.
    var sleepInsight: (Double, Double)? {
        let logs = range(60).compactMap { $0.1 }; guard logs.count >= 6 else { return nil }
        let hi = logs.filter { $0.load >= 40 }, lo = logs.filter { $0.load < 40 }
        guard !hi.isEmpty, !lo.isEmpty else { return nil }
        return (hi.map(\.sleepHours).reduce(0, +) / Double(hi.count), lo.map(\.sleepHours).reduce(0, +) / Double(lo.count))
    }
    func daysWith(_ id: String, _ n: Int = 30) -> (Int, Double) {
        let v = range(n).compactMap { $0.1?.symptoms[id] }
        return (v.count, v.isEmpty ? 0 : Double(v.reduce(0, +)) / Double(v.count))
    }

    // MARK: Demo (screenshots)
    func loadDemo() {
        loading = true
        name = "Sarah"
        quiz = QuizResult(score: 72, age: 46)
        var r = SystemRandomNumberGenerator()
        var out: [String: DayLog] = [:]
        let c = Calendar.current; let today = c.startOfDay(for: Date())
        for k in 0..<75 {
            let d = c.date(byAdding: .day, value: -k, to: today)!
            if k % 11 == 6 { continue }
            var l = DayLog()
            let cycleDay = (k + 9) % 33
            l.period = cycleDay < 5 && k > 2
            let bad = Bool.random(using: &r) && k % 3 == 0
            l.triggers = Set([bad ? Trigger.alcohol : nil, k % 2 == 0 ? .caffeine : nil, k % 4 == 1 ? .stress : nil, k % 5 == 0 ? .exercise : nil, bad ? .badSleep : nil].compactMap { $0 })
            let base = (l.triggers.contains(.alcohol) ? 1 : 0) + (l.triggers.contains(.stress) ? 1 : 0) - (l.triggers.contains(.exercise) ? 1 : 0) + (cycleDay > 26 ? 1 : 0)
            func lv(_ p: Int) -> Int? { let v = max(0, min(3, Int.random(in: 0...2, using: &r) + base + p)); return v == 0 ? nil : v }
            for (id, p) in [("hot_flashes", 0), ("night_sweats", 0), ("insomnia", 0), ("brain_fog", 0), ("anxiety", -1), ("joint_pain", -1), ("irritability", -1), ("fatigue", 0), ("headaches", -2), ("bloating", -2)] {
                if let v = lv(p) { l.symptoms[id] = v }
            }
            l.sleepHours = max(4, min(8.5, 7.5 - Double(l.symptoms["night_sweats"] ?? 0) * 0.7 - (l.triggers.contains(.alcohol) ? 0.8 : 0)))
            l.mood = max(1, 5 - (l.symptoms["anxiety"] ?? 0) - (l.symptoms["irritability"] ?? 0) / 2)
            out[Self.key(d)] = l
        }
        // today: a fresh, pretty check-in
        out[Self.key(today)] = DayLog(symptoms: ["hot_flashes": 2, "night_sweats": 3, "brain_fog": 2, "joint_pain": 1, "anxiety": 1], period: false, sleepHours: 5.5, mood: 3, triggers: [.caffeine, .stress])
        days = out
        loading = false
        save()
    }
}
