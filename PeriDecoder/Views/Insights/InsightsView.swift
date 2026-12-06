import SwiftUI
import Charts

/// Tab 3: patterns, cycle, triggers, doctor report.
struct InsightsView: View {
    @EnvironmentObject var store: PeriStore
    @EnvironmentObject var gate: Gate
    @EnvironmentObject var ads: AdManager
    @State private var days = 14
    @State private var report: URL?
    @State private var monthCard: Image?
    let open: (Symptom) -> Void

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    reportCard
                    chartCard
                    topCard
                    calendarCard
                    cycleCard
                    triggersCard
                }
                .padding(.horizontal, 16).padding(.bottom, 24)
            }
            .background(Theme.bgGradient.ignoresSafeArea())
            .navigationTitle("Insights")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    if let img = monthCard {
                        ShareLink(item: img, preview: SharePreview(L("My perimenopause month"), image: img)) { Image(systemName: "square.and.arrow.up") }
                    }
                }
            }
            .onAppear { monthCard = ShareCard.render(store: store) }
            .sheet(item: $report, onDismiss: { ads.trigger(.sheetClosed) }) { ReportPreview(url: $0) }
            .onAppear { if ProcessInfo.processInfo.arguments.contains("-report") { report = ReportPDF.file(store) } }
        }
    }

    private var reportCard: some View {
        Button { gate.require(.report) { report = ReportPDF.file(store) } } label: {
            HStack(spacing: 14) {
                Image(systemName: "doc.text.fill").font(.title).foregroundStyle(.white)
                    .frame(width: 54, height: 54).background(.white.opacity(0.2)).clipShape(RoundedRectangle(cornerRadius: 14))
                VStack(alignment: .leading, spacing: 3) {
                    Text("Doctor report").font(.headline).foregroundStyle(.white)
                    Text("Your symptoms, cycle and patterns on one page").font(.caption).foregroundStyle(.white.opacity(0.85))
                }
                Spacer()
                if !gate.isUnlocked(.report) { PremiumBadge() } else { Image(systemName: "chevron.right").foregroundStyle(.white) }
            }
            .padding(16).background(Theme.sunset).clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var chartCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Symptom load").font(.headline)
                Spacer()
                Picker("", selection: Binding(get: { days }, set: { v in
                    if v > AppConfig.freeHistoryDays { gate.require(.history) { days = v } } else { days = v }
                })) {
                    Text("14 d").tag(14); Text("30 d").tag(30); Text("90 d").tag(90)
                }
                .pickerStyle(.segmented).frame(width: 170)
            }
            Chart {
                ForEach(store.range(days), id: \.0) { d, l in
                    if let l {
                        AreaMark(x: .value("Day", d, unit: .day), y: .value("Load", l.load))
                            .foregroundStyle(LinearGradient(colors: [Theme.primary.opacity(0.5), .clear], startPoint: .top, endPoint: .bottom))
                            .interpolationMethod(.catmullRom)
                        LineMark(x: .value("Day", d, unit: .day), y: .value("Load", l.load))
                            .foregroundStyle(Theme.gradient).lineStyle(StrokeStyle(lineWidth: 3)).interpolationMethod(.catmullRom)
                        if l.period {
                            PointMark(x: .value("Day", d, unit: .day), y: .value("Load", 0)).foregroundStyle(Color.red).symbolSize(40)
                        }
                    }
                }
            }
            .chartYScale(domain: 0...100)
            .frame(height: 170)
            HStack(spacing: 14) {
                if let a = store.avgLoad(7), let b = store.avgLoad(7, offset: 7) {
                    let d = Int((a - b).rounded())
                    Label(String(format: L(d <= 0 ? "%d points better than last week" : "%d points worse than last week"), abs(d)), systemImage: d <= 0 ? "arrow.down.right.circle.fill" : "arrow.up.right.circle.fill")
                        .font(.caption.bold()).foregroundStyle(d <= 0 ? .green : Theme.secondary)
                }
                Spacer()
                Label("Period", systemImage: "circle.fill").font(.caption2).foregroundStyle(.red)
            }
        }
        .card()
    }

    private var topCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Your top symptoms (30 days)").font(.headline)
            let top = store.top(30).prefix(6)
            ForEach(Array(top), id: \.0.id) { s, n, avg in
                Button { open(s) } label: {
                    HStack(spacing: 10) {
                        Text(s.emoji).font(.title3)
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text(verbatim: s.title).font(.subheadline.weight(.semibold)).foregroundStyle(.white)
                                Spacer()
                                Text(verbatim: String(format: L("%d days"), n)).font(.caption.bold()).foregroundStyle(.secondary)
                            }
                            GeometryReader { g in
                                Capsule().fill(.white.opacity(0.08)).overlay(alignment: .leading) {
                                    Capsule().fill(Theme.level(Int(avg.rounded())).gradient).frame(width: g.size.width * CGFloat(n) / 30)
                                }
                            }
                            .frame(height: 8)
                        }
                    }
                }
                .buttonStyle(.plain)
            }
            if top.isEmpty { Text("Check in for a few days to see your patterns.").font(.subheadline).foregroundStyle(.secondary) }
        }
        .card()
    }

    private var calendarCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Last 5 weeks").font(.headline)
            let cells = store.range(35)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 7), spacing: 6) {
                ForEach(cells, id: \.0) { d, l in
                    let v = l?.load ?? -1
                    RoundedRectangle(cornerRadius: 7)
                        .fill(v < 0 ? Color.white.opacity(0.05) : Theme.level(v == 0 ? 0 : (v < 25 ? 1 : (v < 50 ? 2 : 3))))
                        .frame(height: 34)
                        .overlay {
                            Text(verbatim: "\(Calendar.current.component(.day, from: d))").font(.caption2.bold()).foregroundStyle(.white.opacity(0.8))
                        }
                        .overlay(alignment: .topTrailing) { if l?.period == true { Circle().fill(.red).frame(width: 7, height: 7).padding(3) } }
                }
            }
            HStack(spacing: 12) {
                ForEach(1...3, id: \.self) { i in
                    HStack(spacing: 4) { RoundedRectangle(cornerRadius: 3).fill(Theme.level(i)).frame(width: 12, height: 12); Text(verbatim: [L("Mild"), L("Moderate"), L("Strong")][i - 1]).font(.caption2) }
                }
            }
            .foregroundStyle(.secondary)
        }
        .card()
    }

    private var cycleCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Your cycle").font(.headline)
            let lens = store.cycleLengths
            HStack {
                cyc(store.daysSincePeriod.map { "\($0 + 1)" } ?? "–", L("cycle day"))
                cyc(lens.isEmpty ? "–" : "\(lens.reduce(0, +) / lens.count)", L("avg cycle (days)"))
                cyc(lens.count < 2 ? "–" : "\(lens.min()!)–\(lens.max()!)", L("range (days)"))
            }
            if lens.count >= 2, (lens.max()! - lens.min()!) >= 7 {
                Text("Your cycle length varies by 7+ days. This is one of the classic signs of early perimenopause.")
                    .font(.caption).foregroundStyle(Theme.secondary)
            } else {
                Text("Log your period days to track how your cycle changes.").font(.caption).foregroundStyle(.secondary)
            }
        }
        .card()
    }
    private func cyc(_ v: String, _ t: String) -> some View {
        VStack(spacing: 2) { Text(verbatim: v).font(.title2.bold()).foregroundStyle(Theme.gradient); Text(verbatim: t).font(.caption2).foregroundStyle(.secondary) }.frame(maxWidth: .infinity)
    }

    private var triggersCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Trigger decoder").font(.headline)
                Spacer()
                if !gate.isUnlocked(.patterns) { PremiumBadge() }
            }
            let impact = store.triggerImpact()
            if gate.isUnlocked(.patterns) {
                ForEach(impact, id: \.0) { t, pct, n in
                    HStack {
                        Text(verbatim: "\(t.emoji) \(t.title)").font(.subheadline)
                        Spacer()
                        Text(verbatim: pct > 0 ? String(format: L("+%d%% symptoms"), pct) : String(format: L("%d%% symptoms"), pct))
                            .font(.subheadline.bold()).foregroundStyle(pct > 0 ? Theme.primary : .green)
                    }
                }
                if let s = store.sleepInsight {
                    Text(verbatim: String(format: L("On tough days you slept %@ h, vs %@ h on good days."), String(format: "%.1f", s.0), String(format: "%.1f", s.1)))
                        .font(.caption).foregroundStyle(.secondary)
                }
                if impact.isEmpty { Text("Tag what you had each day (coffee, wine, stress…) to see what makes your symptoms worse.").font(.caption).foregroundStyle(.secondary) }
            } else {
                Text("Find out if coffee, wine, sugar or stress make your symptoms worse.").font(.subheadline).foregroundStyle(.secondary)
                ForEach(impact.prefix(2), id: \.0) { t, _, _ in
                    HStack { Text(verbatim: "\(t.emoji) \(t.title)"); Spacer(); Text(verbatim: "+??%").bold().blur(radius: 4) }.font(.subheadline)
                }
                Button { gate.require(.patterns) {} } label: {
                    Label("Decode my triggers", systemImage: "lock.open.fill").font(.subheadline.bold()).frame(maxWidth: .infinity).padding(.vertical, 11)
                        .background(Theme.gradient).foregroundStyle(Theme.background).clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .card()
    }
}

extension URL: @retroactive Identifiable { public var id: String { absoluteString } }

struct ReportPreview: View {
    @Environment(\.dismiss) private var dismiss
    let url: URL
    var body: some View {
        NavigationStack {
            PDFPreview(url: url)
                .ignoresSafeArea(edges: .bottom)
                .navigationTitle("Doctor report")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } }
                    ToolbarItem(placement: .primaryAction) { ShareLink(item: url) { Image(systemName: "square.and.arrow.up") } }
                }
        }
    }
}
