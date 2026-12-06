import SwiftUI

/// Tab 1: 20-second daily check-in.
struct TodayView: View {
    @EnvironmentObject var store: PeriStore
    @EnvironmentObject var ads: AdManager
    @EnvironmentObject var gate: Gate
    @EnvironmentObject var purchases: PurchaseManager
    @State private var showAll = false
    let open: (Symptom) -> Void

    private var log: DayLog { store.log() }
    private var shown: [Symptom] {
        let logged = log.symptoms.keys.filter { !SymptomLibrary.quick.contains($0) }
        return (SymptomLibrary.quick + logged).compactMap(SymptomLibrary.symptom)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    hero
                    symptomsCard
                    periodSleepCard
                    moodCard
                    triggersCard
                    Text("Saved automatically. Not medical advice: see your doctor about any symptom that worries you.")
                        .font(.caption2).foregroundStyle(.white.opacity(0.45)).multilineTextAlignment(.center).padding(.horizontal)
                }
                .padding(.horizontal, 16).padding(.bottom, 24)
            }
            .background(Theme.bgGradient.ignoresSafeArea())
            .navigationTitle(greeting)
            .toolbar {
                if !purchases.isPremium {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button { gate.showPaywall = true } label: { Image(systemName: "crown.fill").foregroundStyle(Theme.gradient) }
                    }
                }
            }
            .sheet(isPresented: $showAll) { AllSymptomsSheet() }
        }
    }

    private var greeting: String {
        let h = Calendar.current.component(.hour, from: Date())
        let g = h < 12 ? L("Good morning") : (h < 18 ? L("Good afternoon") : L("Good evening"))
        return store.name.isEmpty ? g : "\(g), \(store.name)"
    }

    private var hero: some View {
        HStack(spacing: 18) {
            LoadRing(value: log.load, size: 110)
            VStack(alignment: .leading, spacing: 6) {
                Text("Today's symptom load").font(.caption.bold()).foregroundStyle(.white.opacity(0.85))
                Text(verbatim: loadWord(log.load)).font(.title2.bold()).foregroundStyle(.white)
                if let week = store.avgLoad(7, offset: 1), log.load > 0 {
                    let diff = Double(log.load) - week
                    Label(String(format: L(diff >= 0 ? "%d above your week" : "%d below your week"), Int(abs(diff).rounded())),
                          systemImage: diff >= 0 ? "arrow.up.right" : "arrow.down.right")
                        .font(.caption.bold()).foregroundStyle(.white.opacity(0.9))
                }
                HStack(spacing: 4) {
                    Image(systemName: "flame.fill")
                    Text(verbatim: String(format: L("%d-day streak"), store.streak))
                }
                .font(.caption.bold()).padding(.horizontal, 10).padding(.vertical, 5).background(.white.opacity(0.18)).clipShape(Capsule()).foregroundStyle(.white)
            }
            Spacer(minLength: 0)
        }
        .padding(18)
        .background(Theme.sunset)
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
    }

    private var symptomsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("How do you feel?").font(.headline)
                Spacer()
                Text("Tap 1-3×").font(.caption).foregroundStyle(.secondary)
            }
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                ForEach(shown) { s in
                    let v = log.symptoms[s.id] ?? 0
                    Button {
                        store.toggle(s.id)
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    } label: {
                        VStack(spacing: 4) {
                            Text(s.emoji).font(.system(size: 26))
                            Text(verbatim: s.title).font(.caption2.weight(.semibold)).multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.8)
                            HStack(spacing: 3) { ForEach(1...3, id: \.self) { i in Circle().fill(i <= v ? Color.white : Color.white.opacity(0.25)).frame(width: 5, height: 5) } }
                        }
                        .frame(maxWidth: .infinity, minHeight: 86).padding(4)
                        .background(v > 0 ? AnyShapeStyle(Theme.level(v).gradient) : AnyShapeStyle(Color.white.opacity(0.07)))
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .contextMenu { Button { open(s) } label: { Label("Decode this symptom", systemImage: "sparkles") } }
                }
            }
            Button { showAll = true } label: {
                Label("More symptoms", systemImage: "plus.circle.fill").font(.subheadline.bold()).frame(maxWidth: .infinity).padding(.vertical, 10)
                    .background(Color.white.opacity(0.07)).clipShape(Capsule())
            }
            .buttonStyle(.plain)
        }
        .card()
    }

    private var periodSleepCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Toggle(isOn: Binding(get: { log.period }, set: { var l = log; l.period = $0; store.set(l) })) {
                Label("Period today", systemImage: "drop.fill").font(.subheadline.bold())
            }
            .tint(Theme.primary)
            if let d = store.daysSincePeriod, !log.period {
                Text(verbatim: String(format: L("Day %d since your last period"), d + 1)).font(.caption).foregroundStyle(.secondary)
            }
            Divider().overlay(.white.opacity(0.1))
            HStack {
                Label("Sleep", systemImage: "moon.stars.fill").font(.subheadline.bold())
                Spacer()
                Text(verbatim: String(format: L("%@ h"), String(format: "%.1f", log.sleepHours))).font(.headline).foregroundStyle(Theme.secondary)
            }
            Slider(value: Binding(get: { log.sleepHours }, set: { var l = log; l.sleepHours = $0; store.set(l) }), in: 2...11, step: 0.5)
        }
        .card()
    }

    private var moodCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Mood").font(.headline)
            HStack {
                ForEach(1...5, id: \.self) { m in
                    Button { var l = log; l.mood = m; store.set(l) } label: {
                        Text(["😣", "😕", "😐", "🙂", "😊"][m - 1]).font(.system(size: 30))
                            .frame(maxWidth: .infinity).padding(.vertical, 8)
                            .background(log.mood == m && !log.isEmpty ? Theme.primary.opacity(0.35) : .clear).clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .card()
    }

    private var triggersCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Today I had…").font(.headline)
            FlowLayout(spacing: 8) {
                ForEach(Trigger.allCases) { t in
                    let on = log.triggers.contains(t)
                    Button {
                        var l = log; if on { l.triggers.remove(t) } else { l.triggers.insert(t) }; store.set(l)
                    } label: {
                        Text(verbatim: "\(t.emoji) \(t.title)").font(.subheadline.weight(.semibold))
                            .padding(.horizontal, 12).padding(.vertical, 8)
                            .background(on ? AnyShapeStyle(Theme.gradient) : AnyShapeStyle(Color.white.opacity(0.08)))
                            .foregroundStyle(on ? Theme.background : .white).clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .card()
    }
}

func loadWord(_ v: Int) -> String {
    switch v { case 0: return L("Feeling good"); case 1..<25: return L("Mild day"); case 25..<50: return L("Noticeable"); case 50..<75: return L("Tough day"); default: return L("Very hard day") }
}

struct LoadRing: View {
    let value: Int
    var size: CGFloat = 110
    var body: some View {
        ZStack {
            Circle().stroke(.white.opacity(0.22), lineWidth: size * 0.1)
            Circle().trim(from: 0, to: CGFloat(value) / 100).stroke(.white, style: StrokeStyle(lineWidth: size * 0.1, lineCap: .round))
                .rotationEffect(.degrees(-90)).animation(.snappy, value: value)
            VStack(spacing: 0) {
                Text(verbatim: "\(value)").font(.system(size: size * 0.32, weight: .bold, design: .rounded)).foregroundStyle(.white)
                    .contentTransition(.numericText()).animation(.snappy, value: value)
                Text(verbatim: "/100").font(.system(size: size * 0.11, weight: .semibold)).foregroundStyle(.white.opacity(0.8))
            }
        }
        .frame(width: size, height: size)
    }
}

struct AllSymptomsSheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var store: PeriStore
    var body: some View {
        NavigationStack {
            List {
                ForEach(SymptomGroup.allCases) { g in
                    Section(g.title) {
                        ForEach(SymptomLibrary.all.filter { $0.group == g }) { s in
                            let v = store.log().symptoms[s.id] ?? 0
                            Button { store.toggle(s.id) } label: {
                                HStack {
                                    Text(s.emoji)
                                    Text(verbatim: s.title).foregroundStyle(.white)
                                    Spacer()
                                    HStack(spacing: 4) { ForEach(1...3, id: \.self) { i in Circle().fill(i <= v ? Theme.level(v) : .white.opacity(0.15)).frame(width: 9, height: 9) } }
                                }
                            }
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.bgGradient.ignoresSafeArea())
            .navigationTitle("All symptoms")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() }.bold() } }
        }
    }
}

/// Simple wrapping layout for chips.
struct FlowLayout: Layout {
    var spacing: CGFloat = 8
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let w = proposal.width ?? 300; var x: CGFloat = 0, y: CGFloat = 0, row: CGFloat = 0
        for s in subviews {
            let sz = s.sizeThatFits(.unspecified)
            if x + sz.width > w { x = 0; y += row + spacing; row = 0 }
            x += sz.width + spacing; row = max(row, sz.height)
        }
        return CGSize(width: w, height: y + row)
    }
    func placeSubviews(in b: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = b.minX, y = b.minY, row: CGFloat = 0
        for s in subviews {
            let sz = s.sizeThatFits(.unspecified)
            if x + sz.width > b.maxX { x = b.minX; y += row + spacing; row = 0 }
            s.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(sz))
            x += sz.width + spacing; row = max(row, sz.height)
        }
    }
}
