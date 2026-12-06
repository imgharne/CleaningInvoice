import UIKit
import SwiftUI
import PDFKit

/// A one-page summary for a doctor's appointment.
@MainActor
enum ReportPDF {
    static func file(_ s: PeriStore) -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(L("Perimenopause symptom report") + ".pdf")
        try? make(s).write(to: url)
        return url
    }

    static func make(_ s: PeriStore) -> Data {
        let W: CGFloat = 612, H: CGFloat = 792, M: CGFloat = 44
        let rose = UIColor(red: 0.85, green: 0.30, blue: 0.45, alpha: 1)
        let r = UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: W, height: H))
        return r.pdfData { ctx in
            ctx.beginPage()
            var y: CGFloat = M
            func text(_ t: String, _ x: CGFloat, _ y: CGFloat, _ w: CGFloat, size: CGFloat = 10, bold: Bool = false, color: UIColor = .darkGray) -> CGFloat {
                let a: [NSAttributedString.Key: Any] = [.font: bold ? UIFont.boldSystemFont(ofSize: size) : UIFont.systemFont(ofSize: size), .foregroundColor: color]
                let h = (t as NSString).boundingRect(with: CGSize(width: w, height: 400), options: .usesLineFragmentOrigin, attributes: a, context: nil).height
                (t as NSString).draw(with: CGRect(x: x, y: y, width: w, height: h), options: .usesLineFragmentOrigin, attributes: a, context: nil)
                return ceil(h)
            }
            func header(_ t: String) {
                y += 12; _ = text(t.uppercased(), M, y, W - 2 * M, size: 9, bold: true, color: rose); y += 14
                rose.withAlphaComponent(0.3).setFill(); UIRectFill(CGRect(x: M, y: y, width: W - 2 * M, height: 1)); y += 8
            }
            let df = DateFormatter(); df.dateStyle = .medium
            y += text(L("Perimenopause symptom report"), M, y, W - 2 * M, size: 20, bold: true, color: .black) + 4
            let from = s.range(90).first(where: { $0.1 != nil })?.0 ?? Date()
            var who = s.name.isEmpty ? "" : s.name + " · "
            if let q = s.quiz { who += String(format: L("Age %d · "), q.age) }
            y += text(who + String(format: L("%@ to %@ · %d days logged"), df.string(from: from), df.string(from: Date()), s.range(90).filter { $0.1 != nil }.count), M, y, W - 2 * M, size: 10) + 4

            header(L("Most frequent symptoms (last 30 days)"))
            let top = s.top(30).prefix(10)
            _ = text(L("Symptom"), M, y, 250, size: 9, bold: true); _ = text(L("Days"), M + 300, y, 60, size: 9, bold: true); _ = text(L("Avg intensity (1–3)"), M + 380, y, 140, size: 9, bold: true); y += 16
            for (sym, n, avg) in top {
                _ = text(sym.title, M, y, 280, size: 10, color: .black)
                _ = text("\(n) / 30", M + 300, y, 60, size: 10)
                _ = text(String(format: "%.1f", avg), M + 380, y, 60, size: 10)
                Theme.uiLevel(Int(avg.rounded())).setFill()
                UIBezierPath(roundedRect: CGRect(x: M + 420, y: y + 3, width: CGFloat(n) / 30 * 104, height: 8), cornerRadius: 4).fill()
                y += 17
            }
            if top.isEmpty { y += text(L("No symptoms logged yet."), M, y, W - 2 * M) }

            header(L("Cycle"))
            let starts = s.periodStarts.suffix(6)
            let lens = s.cycleLengths
            y += text(starts.isEmpty ? L("No periods logged.") : String(format: L("Period start dates: %@"), starts.map { df.string(from: $0) }.joined(separator: ", ")), M, y, W - 2 * M) + 3
            if !lens.isEmpty {
                y += text(String(format: L("Cycle lengths: %@ days (average %d, range %d–%d)"), lens.suffix(6).map(String.init).joined(separator: ", "), lens.reduce(0, +) / lens.count, lens.min()!, lens.max()!), M, y, W - 2 * M) + 3
            }

            header(L("Symptom load (0–100) by week"))
            let weeks = (0..<8).reversed().map { k -> (String, Double?) in
                let d = Calendar.current.date(byAdding: .day, value: -k * 7, to: Date())!
                return (DateFormatter.localizedString(from: d, dateStyle: .short, timeStyle: .none), s.avgLoad(7, offset: k * 7))
            }
            let bw = (W - 2 * M) / 8
            for (i, w) in weeks.enumerated() {
                let h = CGFloat(w.1 ?? 0) / 100 * 70
                rose.withAlphaComponent(0.8).setFill()
                UIBezierPath(roundedRect: CGRect(x: M + CGFloat(i) * bw + 8, y: y + 70 - h, width: bw - 16, height: max(h, 1)), cornerRadius: 3).fill()
                _ = text(w.1.map { "\(Int($0))" } ?? "–", M + CGFloat(i) * bw, y + 72, bw, size: 8)
                _ = text(w.0, M + CGFloat(i) * bw, y + 82, bw, size: 7, color: .gray)
            }
            y += 98

            header(L("Possible triggers"))
            let imp = s.triggerImpact().prefix(5)
            if imp.isEmpty { y += text(L("Not enough data yet."), M, y, W - 2 * M) + 3 }
            for (t, pct, n) in imp {
                y += text(String(format: L("%@: symptom load %@%d%% on %d days with it"), t.title, pct > 0 ? "+" : "", pct, n), M, y, W - 2 * M) + 3
            }
            if let sl = s.sleepInsight {
                y += text(String(format: L("Sleep: %@ h on high-symptom days vs %@ h on lower days"), String(format: "%.1f", sl.0), String(format: "%.1f", sl.1)), M, y, W - 2 * M) + 3
            }

            header(L("Questions to ask my doctor"))
            for q in [L("Could these symptoms be perimenopause?"), L("Which tests do you recommend (thyroid, iron, vitamin D)?"),
                      L("What are my treatment options, hormonal and non-hormonal?"), L("What can I do about my most frequent symptoms?")] {
                y += text("•  " + q, M, y, W - 2 * M) + 3
            }
            _ = text(L("Self-reported data from the Peri Decoder app. Not a diagnosis."), M, H - 34, W - 2 * M, size: 8, color: .lightGray)
        }
    }
}

extension Theme {
    static func uiLevel(_ v: Int) -> UIColor {
        switch v { case 1: return UIColor(red: 1.0, green: 0.75, blue: 0.35, alpha: 1); case 2: return UIColor(red: 1.0, green: 0.50, blue: 0.40, alpha: 1); default: return UIColor(red: 0.9, green: 0.25, blue: 0.45, alpha: 1) }
    }
}

struct PDFPreview: UIViewRepresentable {
    let url: URL
    func makeUIView(context: Context) -> PDFView {
        let v = PDFView(); v.autoScales = true; v.backgroundColor = UIColor(white: 0.2, alpha: 1); v.document = PDFDocument(url: url); return v
    }
    func updateUIView(_ v: PDFView, context: Context) {}
}
