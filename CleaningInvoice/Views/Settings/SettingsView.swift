import SwiftUI
import PhotosUI

struct SettingsView: View {
    @EnvironmentObject var store: BizStore
    @EnvironmentObject var gate: Gate
    @EnvironmentObject var purchases: PurchaseManager
    @State private var logoItem: PhotosPickerItem?
    @State private var confirmDelete = false
    @State private var confirmDelete2 = false

    var body: some View {
        NavigationStack {
            Form {
                if !purchases.isPremium {
                    Section {
                        Button { gate.showPaywall = true } label: {
                            HStack(spacing: 12) {
                                Image(systemName: "crown.fill").font(.title2).foregroundStyle(.yellow)
                                VStack(alignment: .leading) {
                                    Text("Clean Invoice Premium").font(.headline).foregroundStyle(Theme.ink)
                                    Text("Unlimited documents, no watermark, no ads").font(.caption).foregroundStyle(.secondary)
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
                Section("Your prices") {
                    money("Base fee", $store.pricing.base)
                    money("Per bedroom", $store.pricing.perBedroom)
                    money("Per bathroom", $store.pricing.perBathroom)
                    money("Per sq ft", $store.pricing.perSqFt)
                    money("Office per sq ft", $store.pricing.officePerSqFt)
                    money("Minimum price", $store.pricing.minimum)
                    money("Pet fee", $store.pricing.petFee)
                    money("Hourly rate", $store.pricing.hourlyRate)
                    NavigationLink("Extras") { AddOnsEditor() }
                }
                Section("Invoices") {
                    Picker("Currency", selection: $store.business.currencyCode) {
                        ForEach(["USD","CAD","GBP","EUR","AUD","NZD","MXN","BRL","CHF","SEK","NOK","DKK","PLN","ZAR","AED","SAR","INR","KZT","UAH","RUB","CNY","JPY"], id: \.self) { Text($0).tag($0) }
                    }
                    HStack { Text("Tax %"); Spacer(); TextField("0", value: $store.business.taxRate, format: .number).keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(width: 70) }
                    Stepper(value: $store.business.dueDays, in: 0...60) { Text(verbatim: String(format: L("Due in %d days"), store.business.dueDays)) }
                    TextField("How to pay (Zelle, Venmo, check…)", text: $store.business.paymentInstructions, axis: .vertical)
                    TextField("Terms (cancellation policy…)", text: $store.business.terms, axis: .vertical)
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
                        Link("Rate Clean Invoice", destination: u)
                    }
                }
                Section {
                    Button(role: .destructive) { confirmDelete = true } label: {
                        Label("Delete my data", systemImage: "trash")
                    }
                } header: { Text("Your data") } footer: {
                    Text("Clean Invoice has no account and no server: your business profile, clients and invoices are stored only on this iPhone. Deleting erases all of it permanently. Subscriptions are managed by Apple in Settings › Apple ID › Subscriptions.")
                }
                #if DEBUG
                Section("Debug") { Button("Toggle premium") { purchases.debugTogglePremium() }; Button("Load demo data") { store.loadDemo() } }
                #endif
            }
            .navigationTitle("Settings")
            .confirmationDialog("Delete my data?", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("Delete everything", role: .destructive) { confirmDelete2 = true }
            } message: { Text("Your business profile, logo, prices, clients and all invoices and estimates will be erased from this iPhone.") }
            .alert("This can't be undone", isPresented: $confirmDelete2) {
                Button("Cancel", role: .cancel) {}
                Button("Delete", role: .destructive) { store.deleteAllData() }
            } message: { Text("All your data will be permanently deleted.") }
            .onChange(of: logoItem) { _, it in
                Task {
                    if let d = try? await it?.loadTransferable(type: Data.self), let img = UIImage(data: d) {
                        store.business.logo = img.preparingThumbnail(of: CGSize(width: 400, height: 400 * img.size.height / max(img.size.width, 1)))?.pngData()
                    }
                }
            }
        }
    }

    private func money(_ t: LocalizedStringKey, _ v: Binding<Double>) -> some View {
        HStack { Text(t); Spacer(); TextField("0", value: v, format: .number).keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(width: 90) }
    }
}

struct AddOnsEditor: View {
    @EnvironmentObject var store: BizStore
    var body: some View {
        Form {
            ForEach($store.pricing.addOns) { $a in
                HStack {
                    TextField("Name", text: $a.name)
                    TextField("0", value: $a.price, format: .number).keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(width: 80)
                }
            }
            .onDelete { store.pricing.addOns.remove(atOffsets: $0) }
            Button { store.pricing.addOns.append(AddOn(name: L("New extra"), price: 20)) } label: { Label("Add extra", systemImage: "plus") }
        }
        .navigationTitle("Extras")
    }
}
