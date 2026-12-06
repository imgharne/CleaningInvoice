import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var purchases: PurchaseManager
    @EnvironmentObject var reminders: ReminderManager
    @EnvironmentObject var gate: Gate
    @EnvironmentObject var store: PeriStore

    private var reminderDate: Binding<Date> {
        Binding(get: { Calendar.current.date(bySettingHour: reminders.hour, minute: reminders.minute, second: 0, of: Date()) ?? Date() },
                set: { let c = Calendar.current.dateComponents([.hour, .minute], from: $0); reminders.hour = c.hour ?? 22; reminders.minute = c.minute ?? 0 })
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    if purchases.isPremium {
                        Label("Premium active", systemImage: "crown.fill").foregroundStyle(Theme.primary)
                    } else {
                        Button { gate.showPaywall = true } label: {
                            HStack {
                                Image(systemName: "crown.fill").foregroundStyle(Theme.gradient)
                                VStack(alignment: .leading) {
                                    Text("Go Premium").font(.headline)
                                    Text("Doctor report, trigger decoder, no ads").font(.caption).foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                    Button("Restore purchases") { Task { await purchases.restore() } }
                }
                Section("Daily reminder") {
                    Toggle("Remind me to check in", isOn: Binding(get: { reminders.enabled }, set: { on in if on { reminders.requestAndEnable() } else { reminders.enabled = false } }))
                    if reminders.enabled {
                        DatePicker("Time", selection: reminderDate, displayedComponents: .hourAndMinute)
                    }
                }
                Section("You") {
                    TextField("First name", text: $store.name)
                    if let q = store.quiz {
                        HStack { Text("Quiz result"); Spacer(); Text(verbatim: "\(q.score)%").foregroundStyle(.secondary) }
                    }
                }
                Section {
                    Text("Peri Decoder is a symptom tracker and educational tool, not a medical device. It does not diagnose or treat any condition. Always talk to your doctor about your symptoms. Seek urgent care for chest pain, fainting, very heavy bleeding, or thoughts of self-harm.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                Section {
                    Button("Language") { if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) } }
                    Link("Privacy Policy", destination: AppConfig.privacyURL)
                    Link("Terms of Use", destination: AppConfig.termsURL)
                    Link("Contact us", destination: AppConfig.supportURL)
                    if !AppConfig.appStoreID.isEmpty, let url = URL(string: "https://apps.apple.com/app/id\(AppConfig.appStoreID)?action=write-review") {
                        Link("Rate the app ⭐️", destination: url)
                    }
                } footer: {
                    Text(verbatim: String(format: L("Version %@"), Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""))
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.bgGradient.ignoresSafeArea())
            .navigationTitle("Settings")
        }
    }
}
