import SwiftUI
import PhotosUI

struct SettingsView: View {
    @EnvironmentObject var store: BizStore
    @EnvironmentObject var gate: Gate
    @EnvironmentObject var purchases: PurchaseManager
    @State private var logoItem: PhotosPickerItem?

    var body: some View {
        NavigationStack {
            Form {
                if !purchases.isPremium {
                    Section {
                        Button { gate.showPaywall = true } label: {
                            HStack(spacing: 12) {
                                Image(systemName: "crown.fill").font(.title2).foregroundStyle(.yellow)
                                VStack(alignment: .leading) {
                                    Text("Stitch Price Premium").font(.headline).foregroundStyle(Theme.ink)
                                    Text("Unlimited items, orders and insights, no ads").font(.caption).foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                }
                Section("Business") {
                    HStack {
                        if let d = store.business.logo, let img = UIImage(data: d) {
                            Image(uiImage: img).resizable().scaledToFit().frame(width: 56, height: 56).clipShape(RoundedRectangle(cornerRadius: 10))
                        } else {
                            Image(systemName: "photo.badge.plus").font(.title).foregroundStyle(Theme.primary).frame(width: 56, height: 56)
                        }
                        PhotosPicker(selection: $logoItem, matching: .images) { Text(store.business.logo == nil ? "Add your logo" : "Change logo") }
                        if store.business.logo != nil { Spacer(); Button("Remove", role: .destructive) { store.business.logo = nil } }
                    }
                    TextField("Business name", text: $store.business.name)
                    TextField("Phone", text: $store.business.phone).keyboardType(.phonePad)
                    TextField("Email", text: $store.business.email).keyboardType(.emailAddress).textInputAutocapitalization(.never)
                    TextField("Address", text: $store.business.address, axis: .vertical)
                    TextField("Website", text: $store.business.website).textInputAutocapitalization(.never)
                }
                Section {
                    money("Your hourly rate", $store.settings.hourlyRate)
                    percent("Profit on top of cost", $store.settings.profitPercent)
                    HStack { Text("Retail = wholesale ×"); Spacer(); TextField("2", value: $store.settings.retailMultiplier, format: .number).keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(width: 70) }
                    money("Packaging per item", $store.settings.defaultPackaging)
                } header: { Text("Pricing formula") } footer: {
                    Text("Cost = yarn + extras + packaging + (time × hourly rate). Wholesale = cost + profit. Retail = wholesale × multiplier.")
                }
                Section {
                    percent("Etsy fees", $store.settings.etsyPercent)
                    money("Etsy fixed fee per order", $store.settings.etsyFixed)
                } header: { Text("Etsy") } footer: { Text("Default: 6.5% transaction + 3% payment processing, $0.20 listing + $0.25.") }
                Section {
                    NavigationLink { YarnStashView() } label: { Label("Yarn stash", systemImage: "basket.fill") }
                    NavigationLink { ClientsView(open: { _ in }) } label: { Label("Clients", systemImage: "person.2.fill") }
                }
                Section("Invoices") {
                    Picker("Currency", selection: $store.business.currencyCode) {
                        ForEach(["USD","CAD","GBP","EUR","AUD","NZD","MXN","BRL","CHF","SEK","NOK","DKK","PLN","ZAR","AED","SAR","INR","KZT","UAH","RUB","CNY","JPY"], id: \.self) { Text($0).tag($0) }
                    }
                    HStack { Text("Tax %"); Spacer(); TextField("0", value: $store.business.taxRate, format: .number).keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(width: 70) }
                    Stepper(value: $store.business.dueDays, in: 0...60) { Text(verbatim: String(format: L("Due in %d days"), store.business.dueDays)) }
                    TextField("How to pay (Venmo, PayPal, cash…)", text: $store.business.paymentInstructions, axis: .vertical)
                    TextField("Terms (deposits, returns…)", text: $store.business.terms, axis: .vertical)
                    HStack {
                        Text("Color")
                        Spacer()
                        ForEach(DocTemplate.colors.indices, id: \.self) { i in
                            Circle().fill(Color(DocTemplate.colors[i])).frame(width: 24, height: 24)
                                .overlay(Circle().stroke(Theme.ink, lineWidth: store.business.templateColor == i ? 2 : 0).padding(-3))
                                .onTapGesture { store.business.templateColor = i }
                        }
                    }
                }
                Section {
                    Button("Restore purchases") { Task { await purchases.restore() } }
                    Link("Privacy policy", destination: AppConfig.privacyURL)
                    Link("Terms of use", destination: AppConfig.termsURL)
                    Link("Support", destination: AppConfig.supportURL)
                    if !AppConfig.appStoreID.isEmpty, let u = URL(string: "https://apps.apple.com/app/id\(AppConfig.appStoreID)?action=write-review") {
                        Link("Rate Stitch Price", destination: u)
                    }
                }
                #if DEBUG
                Section("Debug") { Button("Toggle premium") { purchases.debugTogglePremium() }; Button("Load demo data") { store.loadDemo() } }
                #endif
            }
            .navigationTitle("Settings")
            .onChange(of: logoItem) { _, it in
                Task {
                    if let d = try? await it?.loadTransferable(type: Data.self), let img = UIImage(data: d) {
                        store.business.logo = img.preparingThumbnail(of: CGSize(width: 400, height: 400 * img.size.height / max(img.size.width, 1)))?.pngData()
                    }
                }
            }
        }
    }

    private func percent(_ t: LocalizedStringKey, _ v: Binding<Double>) -> some View {
        HStack { Text(t); Spacer(); TextField("0", value: v, format: .number).keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(width: 60); Text(verbatim: "%").foregroundStyle(.secondary) }
    }
    private func money(_ t: LocalizedStringKey, _ v: Binding<Double>) -> some View {
        HStack { Text(t); Spacer(); TextField("0", value: v, format: .number).keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(width: 90) }
    }
}

