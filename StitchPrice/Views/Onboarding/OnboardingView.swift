import SwiftUI
import PhotosUI

/// welcome → business → prices → paywall
struct OnboardingView: View {
    @AppStorage("hasCompletedOnboarding") private var done = false
    @EnvironmentObject var store: BizStore
    @EnvironmentObject var gate: Gate
    @State private var step = 0
    @State private var logoItem: PhotosPickerItem?
    @State private var paywall = false

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 6) { ForEach(0..<3) { i in Capsule().fill(i <= step ? Theme.primary : Theme.primary.opacity(0.2)).frame(height: 5) } }
                .padding(.horizontal, 24).padding(.top, 12)
            TabView(selection: $step) {
                welcome.tag(0); business.tag(1); prices.tag(2)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .animation(.snappy, value: step)
            PrimaryButton(title: step == 2 ? "Start pricing" : "Continue", icon: step == 2 ? "sparkles" : nil) {
                if step < 2 { step += 1 } else { paywall = true }
            }
            .padding(24)
        }
        .screenBackground()
        .fullScreenCover(isPresented: $paywall, onDismiss: { done = true }) { PaywallView() }
        .onAppear {
            let a = ProcessInfo.processInfo.arguments
            if let i = a.firstIndex(of: "-step"), i + 1 < a.count, let s = Int(a[i + 1]) { step = s }
        }
        .onChange(of: logoItem) { _, it in
            Task {
                if let d = try? await it?.loadTransferable(type: Data.self), let img = UIImage(data: d) {
                    store.business.logo = img.preparingThumbnail(of: CGSize(width: 400, height: 400 * img.size.height / max(img.size.width, 1)))?.pngData()
                }
            }
        }
    }

    private var welcome: some View {
        VStack(spacing: 22) {
            Spacer()
            Image(systemName: "dollarsign.circle.fill").font(.system(size: 84)).foregroundStyle(Theme.gradient)
            Text("Stop underpricing your crochet").font(.largeTitle.bold()).multilineTextAlignment(.center).foregroundStyle(Theme.ink)
            VStack(alignment: .leading, spacing: 14) {
                row("tag.fill", "A fair price for every item in seconds")
                row("clock.fill", "Time your makes, know your real hourly pay")
                row("hand.raised.fill", "Track commissions, deposits and quotes")
                row("tent.fill", "Market day mode and sales insights")
            }
            Spacer()
        }
        .padding(.horizontal, 28)
    }
    private func row(_ i: String, _ t: LocalizedStringKey) -> some View {
        HStack(spacing: 14) { Image(systemName: i).font(.title2).foregroundStyle(Theme.primary).frame(width: 32); Text(t).font(.headline).foregroundStyle(Theme.ink) }
    }

    private var business: some View {
        VStack(spacing: 18) {
            Text("Your business").font(.title.bold()).foregroundStyle(Theme.ink).padding(.top, 30)
            Text("It appears on your quotes and invoices.").foregroundStyle(.secondary)
            PhotosPicker(selection: $logoItem, matching: .images) {
                Group {
                    if let d = store.business.logo, let img = UIImage(data: d) { Image(uiImage: img).resizable().scaledToFit() }
                    else { VStack { Image(systemName: "photo.badge.plus").font(.largeTitle); Text("Logo").font(.caption) } }
                }
                .frame(width: 110, height: 110).background(.white).foregroundStyle(Theme.primary)
                .clipShape(RoundedRectangle(cornerRadius: 22)).shadow(color: .black.opacity(0.06), radius: 8, y: 3)
            }
            VStack(spacing: 10) {
                field("Shop name", $store.business.name)
                field("Phone", $store.business.phone).keyboardType(.phonePad)
                field("Email", $store.business.email).keyboardType(.emailAddress).textInputAutocapitalization(.never)
            }
            Spacer()
        }
        .padding(.horizontal, 24)
    }
    private func field(_ t: LocalizedStringKey, _ b: Binding<String>) -> some View {
        TextField(t, text: b).padding(14).background(.white).clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private var prices: some View {
        VStack(spacing: 14) {
            Text("What's your time worth?").font(.title.bold()).foregroundStyle(Theme.ink).padding(.top, 30).multilineTextAlignment(.center)
            Text("Most makers charge only for yarn. Your time is the biggest cost.").foregroundStyle(.secondary).multilineTextAlignment(.center)
            VStack(spacing: 0) {
                price("Your hourly rate", $store.settings.hourlyRate); Divider()
                price("Profit on top of cost (%)", $store.settings.profitPercent)
            }
            .card()
            let ex = Item(name: "Bunny", yarns: [YarnUse(grams: 120, costPerGram: 0.05)], extras: [Extra(name: "", cost: 1.6)], minutes: 240)
            Text(verbatim: String(format: L("A 4-hour amigurumi bunny = %@"), Money.text(ex.breakdown(store.settings).retail, store.business.currencyCode)))
                .font(.headline).foregroundStyle(Theme.primary).multilineTextAlignment(.center)
            Text(verbatim: String(format: L("Charging only for yarn: %@"), Money.text((ex.materials(store.settings) * 2).roundedPrice, store.business.currencyCode)))
                .font(.subheadline).foregroundStyle(.secondary)
            Spacer()
        }
        .padding(.horizontal, 24)
    }
    private func price(_ t: LocalizedStringKey, _ v: Binding<Double>) -> some View {
        HStack { Text(t).foregroundStyle(Theme.ink); Spacer(); TextField("0", value: v, format: .number).keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(width: 90).font(.headline) }
            .padding(.vertical, 10)
    }
}
