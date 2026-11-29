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
            PrimaryButton(title: step == 2 ? "Start quoting" : "Continue", icon: step == 2 ? "sparkles" : nil) {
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
            Image(systemName: "sparkles.rectangle.stack.fill").font(.system(size: 84)).foregroundStyle(Theme.gradient)
            Text("Quotes & invoices for cleaners").font(.largeTitle.bold()).multilineTextAlignment(.center).foregroundStyle(Theme.ink)
            VStack(alignment: .leading, spacing: 14) {
                row("dollarsign.circle.fill", "Price any house in 30 seconds")
                row("doc.richtext.fill", "Send branded PDF quotes and invoices")
                row("repeat.circle.fill", "Bill recurring clients in one tap")
                row("chart.bar.fill", "See what's paid and what's overdue")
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
            Text("It appears on every quote and invoice.").foregroundStyle(.secondary)
            PhotosPicker(selection: $logoItem, matching: .images) {
                Group {
                    if let d = store.business.logo, let img = UIImage(data: d) { Image(uiImage: img).resizable().scaledToFit() }
                    else { VStack { Image(systemName: "photo.badge.plus").font(.largeTitle); Text("Logo").font(.caption) } }
                }
                .frame(width: 110, height: 110).background(.white).foregroundStyle(Theme.primary)
                .clipShape(RoundedRectangle(cornerRadius: 22)).shadow(color: .black.opacity(0.06), radius: 8, y: 3)
            }
            VStack(spacing: 10) {
                field("Business name", $store.business.name)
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
            Text("Your prices").font(.title.bold()).foregroundStyle(Theme.ink).padding(.top, 30)
            Text("Typical starting prices. You can change everything later.").foregroundStyle(.secondary).multilineTextAlignment(.center)
            VStack(spacing: 0) {
                price("Base fee", $store.pricing.base); Divider()
                price("Per bedroom", $store.pricing.perBedroom); Divider()
                price("Per bathroom", $store.pricing.perBathroom); Divider()
                price("Minimum price", $store.pricing.minimum)
            }
            .card()
            let ex = Job(type: .standard, bedrooms: 3, bathrooms: 2, sqft: 1500)
            let total = ex.lines(store.pricing).reduce(0) { $0 + $1.total }
            Text(verbatim: String(format: L("A 3 bed / 2 bath standard clean = %@"), Money.text(total, store.business.currencyCode)))
                .font(.headline).foregroundStyle(Theme.primary).multilineTextAlignment(.center)
            Spacer()
        }
        .padding(.horizontal, 24)
    }
    private func price(_ t: LocalizedStringKey, _ v: Binding<Double>) -> some View {
        HStack { Text(t).foregroundStyle(Theme.ink); Spacer(); TextField("0", value: v, format: .number).keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(width: 90).font(.headline) }
            .padding(.vertical, 10)
    }
}
