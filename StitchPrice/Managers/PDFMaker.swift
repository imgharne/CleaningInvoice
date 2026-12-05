import UIKit

enum DocTemplate {
    static let colors: [UIColor] = [
        UIColor(red: 0.15, green: 0.56, blue: 0.72, alpha: 1),   // teal
        UIColor(red: 0.13, green: 0.60, blue: 0.40, alpha: 1),   // green
        UIColor(red: 0.20, green: 0.27, blue: 0.55, alpha: 1),   // navy
        UIColor(red: 0.62, green: 0.30, blue: 0.62, alpha: 1),   // plum
        UIColor(red: 0.85, green: 0.42, blue: 0.20, alpha: 1),   // coral
        UIColor(red: 0.15, green: 0.15, blue: 0.17, alpha: 1),   // black
    ]
}

/// Draws a professional US-Letter PDF for an estimate or invoice.
enum PDFMaker {
    static func make(_ doc: Document, business b: Business, client: Client?, watermark: Bool) -> Data {
        let W: CGFloat = 612, H: CGFloat = 792, M: CGFloat = 40
        let accent = DocTemplate.colors[min(max(b.templateColor, 0), DocTemplate.colors.count - 1)]
        let r = UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: W, height: H))
        let money = { (v: Double) in Money.text(v, b.currencyCode) }
        let dateText = { (d: Date?) in d.map { $0.formatted(date: .abbreviated, time: .omitted) } ?? "–" }

        return r.pdfData { ctx in
            var y: CGFloat = 0
            func newPage() { ctx.beginPage(); y = M; if watermark { footer() } }
            func text(_ s: String, _ x: CGFloat, _ yy: CGFloat, _ w: CGFloat, size: CGFloat = 10, weight: UIFont.Weight = .regular,
                      color: UIColor = .darkGray, align: NSTextAlignment = .left) -> CGFloat {
                let p = NSMutableParagraphStyle(); p.alignment = align; p.lineBreakMode = .byWordWrapping
                let a: [NSAttributedString.Key: Any] = [.font: UIFont.systemFont(ofSize: size, weight: weight), .foregroundColor: color, .paragraphStyle: p]
                let h = (s as NSString).boundingRect(with: CGSize(width: w, height: 1000), options: [.usesLineFragmentOrigin], attributes: a, context: nil).height
                (s as NSString).draw(with: CGRect(x: x, y: yy, width: w, height: h + 2), options: [.usesLineFragmentOrigin], attributes: a, context: nil)
                return ceil(h)
            }
            func footer() {
                _ = text(L("Created with Stitch Price · Free pricing app for makers"), M, H - 28, W - 2 * M, size: 8, color: .lightGray, align: .center)
            }
            func ensure(_ h: CGFloat) { if y + h > H - 50 { newPage() } }

            newPage()
            // Header band
            accent.setFill(); UIRectFill(CGRect(x: 0, y: 0, width: W, height: 6))
            var left: CGFloat = M
            if let data = b.logo, let img = UIImage(data: data) {
                let s = min(64 / img.size.height, 140 / img.size.width)
                let sz = CGSize(width: img.size.width * s, height: img.size.height * s)
                img.draw(in: CGRect(x: M, y: y, width: sz.width, height: sz.height))
                left = M + sz.width + 14
            }
            var by = y
            by += text(b.name.isEmpty ? L("Your handmade shop") : b.name, left, by, 260, size: 16, weight: .bold, color: .black)
            for line in [b.address, b.phone, b.email, b.website] where !line.isEmpty { by += text(line, left, by + 2, 260, size: 9) + 2 }
            var ry = y
            ry += text(doc.kind.title.uppercased(), W - M - 220, ry, 220, size: 24, weight: .heavy, color: accent, align: .right)
            ry += text(doc.numberText, W - M - 220, ry + 2, 220, size: 11, weight: .semibold, color: .black, align: .right) + 6
            ry += text(String(format: L("Date: %@"), dateText(doc.date)), W - M - 220, ry, 220, size: 9, align: .right) + 2
            if let s = doc.serviceDate { ry += text(String(format: L("Ready by: %@"), dateText(s)), W - M - 220, ry, 220, size: 9, align: .right) + 2 }
            if doc.kind == .invoice { ry += text(String(format: L("Due: %@"), dateText(doc.dueDate)), W - M - 220, ry, 220, size: 9, weight: .semibold, color: .black, align: .right) + 2 }
            else { ry += text(L("Valid for 30 days"), W - M - 220, ry, 220, size: 9, align: .right) + 2 }
            y = max(by, ry, y + 64) + 20

            // Bill to
            if let c = client {
                _ = text(doc.kind == .invoice ? L("BILL TO") : L("PREPARED FOR"), M, y, 200, size: 8, weight: .bold, color: accent)
                y += 13
                y += text(c.name, M, y, 300, size: 11, weight: .semibold, color: .black) + 2
                for line in [c.address, c.phone, c.email] where !line.isEmpty { y += text(line, M, y, 300, size: 9) + 1 }
                y += 16
            }

            // Table header
            accent.withAlphaComponent(0.12).setFill()
            UIBezierPath(roundedRect: CGRect(x: M, y: y, width: W - 2 * M, height: 22), cornerRadius: 4).fill()
            _ = text(L("DESCRIPTION"), M + 8, y + 6, 300, size: 8, weight: .bold, color: accent)
            _ = text(L("QTY"), W - M - 210, y + 6, 40, size: 8, weight: .bold, color: accent, align: .right)
            _ = text(L("PRICE"), W - M - 160, y + 6, 70, size: 8, weight: .bold, color: accent, align: .right)
            _ = text(L("AMOUNT"), W - M - 88, y + 6, 80, size: 8, weight: .bold, color: accent, align: .right)
            y += 30
            for it in doc.items {
                ensure(34)
                let h1 = text(it.name, M + 8, y, 330, size: 10, weight: .medium, color: .black)
                var h = h1
                if !it.detail.isEmpty { h += text(it.detail, M + 8, y + h1 + 1, 330, size: 8, color: .gray) + 1 }
                let q = it.qty.rounded() == it.qty ? String(Int(it.qty)) : String(format: "%.1f", it.qty)
                _ = text(q, W - M - 210, y, 40, size: 10, align: .right)
                _ = text(money(it.price), W - M - 160, y, 70, size: 10, align: .right)
                _ = text(money(it.total), W - M - 88, y, 80, size: 10, weight: .medium, color: .black, align: .right)
                y += max(h, 14) + 8
                UIColor(white: 0.9, alpha: 1).setFill(); UIRectFill(CGRect(x: M, y: y - 4, width: W - 2 * M, height: 0.5))
            }
            // Totals
            ensure(110); y += 6
            func row(_ l: String, _ v: String, bold: Bool = false) {
                _ = text(l, W - M - 250, y, 150, size: bold ? 12 : 10, weight: bold ? .bold : .regular, color: bold ? .black : .darkGray, align: .right)
                _ = text(v, W - M - 98, y, 90, size: bold ? 12 : 10, weight: bold ? .bold : .medium, color: bold ? accent : .black, align: .right)
                y += bold ? 22 : 16
            }
            row(L("Subtotal"), money(doc.subtotal))
            if doc.discount > 0 { row(String(format: L("Discount (%@%%)"), clean(doc.discountPercent)), "−" + money(doc.discount)) }
            if doc.tax > 0 { row(String(format: L("Tax (%@%%)"), clean(doc.taxRate)), money(doc.tax)) }
            accent.setFill(); UIRectFill(CGRect(x: W - M - 250, y: y, width: 250, height: 1)); y += 6
            if doc.deposit > 0 && doc.status != .paid {
                row(L("Total"), money(doc.total))
                row(L("Deposit paid"), "−" + money(doc.deposit))
                row(L("Balance due"), money(doc.balance), bold: true)
            } else {
                row(doc.kind == .invoice ? (doc.status == .paid ? L("Paid") : L("Total due")) : L("Quote total"), money(doc.total), bold: true)
            }
            y += 12

            func block(_ title: String, _ body: String) {
                guard !body.isEmpty else { return }
                ensure(50)
                _ = text(title, M, y, 300, size: 8, weight: .bold, color: accent); y += 13
                y += text(body, M, y, W - 2 * M, size: 9.5) + 14
            }
            block(L("NOTES"), doc.notes)
            if doc.kind == .invoice { block(L("HOW TO PAY"), b.paymentInstructions) }
            block(L("TERMS"), b.terms)
            if doc.kind == .estimate {
                ensure(60)
                _ = text(L("Accepted by (signature & date)"), M, y + 30, 250, size: 8, color: .gray)
                UIColor.lightGray.setFill(); UIRectFill(CGRect(x: M, y: y + 26, width: 250, height: 0.7)); y += 50
            }
            // Photos
            if !doc.photos.isEmpty {
                ensure(170)
                _ = text(L("PHOTOS"), M, y, 300, size: 8, weight: .bold, color: accent); y += 14
                let side: CGFloat = (W - 2 * M - 30) / 4
                for (i, p) in doc.photos.prefix(8).enumerated() {
                    if i > 0 && i % 4 == 0 { y += side + 10; ensure(side + 10) }
                    if let img = UIImage(data: p) {
                        let rect = CGRect(x: M + CGFloat(i % 4) * (side + 10), y: y, width: side, height: side)
                        UIBezierPath(roundedRect: rect, cornerRadius: 6).addClip()
                        img.draw(in: rect.aspectFill(img.size))
                        ctx.cgContext.resetClip()
                    }
                }
                y += side + 14
            }
            ensure(30)
            _ = text(doc.kind == .invoice ? L("Thank you for your business!") : L("Thank you for the opportunity. We look forward to working with you!"),
                     M, y + 6, W - 2 * M, size: 10, weight: .semibold, color: accent, align: .center)
        }
    }

    static func clean(_ v: Double) -> String { v.rounded() == v ? String(Int(v)) : String(format: "%.2f", v) }

    /// Writes the PDF to a temp file named like "Invoice INV-1012 – Emily Johnson.pdf" for sharing.
    static func file(_ doc: Document, business: Business, client: Client?, watermark: Bool) -> URL {
        let name = "\(doc.kind.title) \(doc.numberText)\(client.map { " – " + $0.name } ?? "")".replacingOccurrences(of: "/", with: "-")
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(name + ".pdf")
        try? make(doc, business: business, client: client, watermark: watermark).write(to: url)
        return url
    }
}

private extension CGRect {
    func aspectFill(_ size: CGSize) -> CGRect {
        let s = max(width / size.width, height / size.height)
        let w = size.width * s, h = size.height * s
        return CGRect(x: midX - w / 2, y: midY - h / 2, width: w, height: h)
    }
}
