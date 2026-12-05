import SwiftUI
import PhotosUI

/// Live price result for an item.
struct PriceCard: View {
    @EnvironmentObject var store: BizStore
    let item: Item
    private var cur: String { store.business.currencyCode }

    var body: some View {
        let b = item.breakdown(store.settings)
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Suggested price").font(.caption.bold()).foregroundStyle(.white.opacity(0.85))
                    Text(verbatim: Money.text(b.retail, cur)).font(.system(size: 44, weight: .bold, design: .rounded)).foregroundStyle(.white)
                        .contentTransition(.numericText()).animation(.snappy, value: b.retail)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text("Profit / hour").font(.caption.bold()).foregroundStyle(.white.opacity(0.85))
                    Text(verbatim: Money.text(b.profitPerHour.rounded(toPlaces: 2), cur)).font(.title3.bold()).foregroundStyle(.white)
                }
            }
            HStack(spacing: 8) {
                chip("Wholesale", b.wholesale)
                chip("Etsy", b.etsy)
                chip("Your cost", b.cost.rounded(toPlaces: 2))
            }
            HStack(spacing: 14) {
                Label(Money.text(b.materials.rounded(toPlaces: 2), cur), systemImage: "basket.fill")
                Label(Money.text(b.labor.rounded(toPlaces: 2), cur), systemImage: "clock.fill")
            }
            .font(.caption.weight(.semibold)).foregroundStyle(.white.opacity(0.9))
        }
        .padding(18)
        .background(Theme.gradient)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func chip(_ t: LocalizedStringKey, _ v: Double) -> some View {
        VStack(spacing: 2) {
            Text(t).font(.caption2.bold()).foregroundStyle(.white.opacity(0.8))
            Text(verbatim: Money.text(v, cur)).font(.subheadline.bold()).foregroundStyle(.white)
        }
        .frame(maxWidth: .infinity).padding(.vertical, 8)
        .background(.white.opacity(0.18)).clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

/// The inputs: yarn, extras, time. Shared by the calculator and the item editor.
struct ItemForm: View {
    @EnvironmentObject var store: BizStore
    @EnvironmentObject var gate: Gate
    @Binding var item: Item
    var showName = true
    @State private var photoItem: PhotosPickerItem?
    private var cur: String { store.business.currencyCode }

    var body: some View {
        VStack(spacing: 14) {
            if showName { nameCard }
            yarnCard
            timeCard
            extrasCard
        }
        .onChange(of: photoItem) { _, it in
            Task {
                if let d = try? await it?.loadTransferable(type: Data.self), let img = UIImage(data: d) {
                    item.photo = img.preparingThumbnail(of: CGSize(width: 600, height: 600 * img.size.height / max(img.size.width, 1)))?.jpegData(compressionQuality: 0.75)
                }
            }
        }
    }

    private var nameCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                PhotosPicker(selection: $photoItem, matching: .images) {
                    ItemThumb(item: item, size: 64)
                        .overlay(alignment: .bottomTrailing) { Image(systemName: "camera.circle.fill").font(.title3).foregroundStyle(.white, Theme.primary).offset(x: 4, y: 4) }
                }
                TextField("Item name (e.g. Bunny plush)", text: $item.name).font(.headline)
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(ItemCategory.allCases) { c in
                        Button { item.category = c } label: {
                            Label(c.title, systemImage: c.icon).font(.caption.weight(.semibold))
                                .padding(.horizontal, 10).padding(.vertical, 7)
                                .background(item.category == c ? Theme.primary : Theme.primary.opacity(0.08))
                                .foregroundStyle(item.category == c ? .white : Theme.ink).clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .card()
    }

    private var yarnCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Yarn", systemImage: "basket.fill").font(.subheadline.bold()).foregroundStyle(Theme.ink)
                Spacer()
                Menu {
                    Button { item.yarns.append(YarnUse()) } label: { Label("Other yarn", systemImage: "square.and.pencil") }
                    ForEach(store.yarns) { y in
                        Button(y.label) { item.yarns.append(YarnUse(yarnID: y.id, name: y.label, grams: 50, costPerGram: y.costPerGram)) }
                    }
                } label: { Label("Add", systemImage: "plus.circle.fill").font(.subheadline.bold()) }
            }
            ForEach($item.yarns) { $u in
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        if u.yarnID == nil {
                            TextField("Yarn name", text: $u.name).font(.subheadline)
                        } else {
                            Text(verbatim: u.name).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.ink).lineLimit(1)
                        }
                        Spacer()
                        Text(verbatim: Money.text((u.grams * u.costPerGram).rounded(toPlaces: 2), cur)).font(.subheadline.bold()).foregroundStyle(Theme.primary)
                        if item.yarns.count > 1 {
                            Button { item.yarns.removeAll { $0.id == u.id } } label: { Image(systemName: "minus.circle.fill").foregroundStyle(.secondary) }.buttonStyle(.plain)
                        }
                    }
                    HStack {
                        Text(verbatim: String(format: L("%d g used"), Int(u.grams))).font(.caption).foregroundStyle(.secondary).frame(width: 82, alignment: .leading)
                        Slider(value: $u.grams, in: 5...1500, step: 5)
                    }
                    if u.yarnID == nil {
                        HStack {
                            Text("Price per 100 g").font(.caption).foregroundStyle(.secondary)
                            Spacer()
                            TextField("6", value: Binding(get: { (u.costPerGram * 100).rounded(toPlaces: 2) }, set: { u.costPerGram = $0 / 100 }), format: .number)
                                .keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(width: 70)
                        }
                    }
                }
                if u.id != item.yarns.last?.id { Divider() }
            }
        }
        .card()
    }

    private var timeCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label("Time to make", systemImage: "clock.fill").font(.subheadline.bold()).foregroundStyle(Theme.ink)
                Spacer()
                Text(verbatim: Dur.text(item.minutes)).font(.headline).foregroundStyle(Theme.primary)
            }
            Slider(value: $item.minutes, in: 10...2400, step: 5)
            HStack {
                Text(verbatim: String(format: L("Your rate: %@ / hour"), Money.text(store.settings.hourlyRate, cur))).font(.caption).foregroundStyle(.secondary)
                Spacer()
                Stepper("", value: $store.settings.hourlyRate, in: 1...200, step: 1).labelsHidden()
            }
        }
        .card()
    }

    private var extrasCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("Extras", systemImage: "sparkles").font(.subheadline.bold()).foregroundStyle(Theme.ink)
                Spacer()
                Menu {
                    ForEach(Extra.presets, id: \.self) { e in Button("\(e.name) · \(Money.text(e.cost, cur))") { item.extras.append(Extra(name: e.name, cost: e.cost)) } }
                    Button { item.extras.append(Extra(name: "", cost: 1)) } label: { Label("Custom", systemImage: "square.and.pencil") }
                } label: { Label("Add", systemImage: "plus.circle.fill").font(.subheadline.bold()) }
            }
            ForEach($item.extras) { $e in
                HStack {
                    TextField("Name", text: $e.name).font(.subheadline)
                    TextField("0", value: $e.cost, format: .number).keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(width: 60)
                    Button { item.extras.removeAll { $0.id == e.id } } label: { Image(systemName: "minus.circle.fill").foregroundStyle(.secondary) }.buttonStyle(.plain)
                }
            }
            if item.extras.isEmpty { Text("Safety eyes, stuffing, zippers, buttons, labels…").font(.caption).foregroundStyle(.secondary) }
        }
        .card()
    }
}

extension Extra {
    static var presets: [Extra] {
        [Extra(name: L("Safety eyes"), cost: 0.40), Extra(name: L("Stuffing"), cost: 1.20), Extra(name: L("Buttons"), cost: 1.50),
         Extra(name: L("Zipper"), cost: 2), Extra(name: L("Lining"), cost: 3), Extra(name: L("Keyring"), cost: 0.35),
         Extra(name: L("Bag handles"), cost: 4), Extra(name: L("Brand label"), cost: 0.30), Extra(name: L("Gift box"), cost: 1.50)]
    }
}

enum Dur {
    static func text(_ minutes: Double) -> String {
        let m = Int(minutes.rounded()); let h = m / 60, r = m % 60
        if h == 0 { return String(format: L("%d min"), r) }
        return r == 0 ? String(format: L("%d h"), h) : String(format: L("%d h %d min"), h, r)
    }
}

struct ItemThumb: View {
    let item: Item
    var size: CGFloat = 52
    var body: some View {
        Group {
            if let d = item.photo, let img = UIImage(data: d) {
                Image(uiImage: img).resizable().scaledToFill()
            } else {
                Image(systemName: item.category.icon).font(.system(size: size * 0.42)).foregroundStyle(.white)
                    .frame(maxWidth: .infinity, maxHeight: .infinity).background(Theme.gradient)
            }
        }
        .frame(width: size, height: size).clipShape(RoundedRectangle(cornerRadius: size * 0.25, style: .continuous))
    }
}
