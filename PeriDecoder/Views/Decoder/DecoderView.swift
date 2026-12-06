import SwiftUI

/// Tab 2: the symptom decoder library.
struct DecoderView: View {
    @EnvironmentObject var store: PeriStore
    @State private var search = ""
    let open: (Symptom) -> Void

    private var list: [Symptom] { SymptomLibrary.all.filter { search.isEmpty || $0.title.localizedCaseInsensitiveContains(search) } }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    if search.isEmpty, let top = store.top(30).first {
                        Button { open(top.0) } label: {
                            HStack(spacing: 14) {
                                Text(top.0.emoji).font(.system(size: 44))
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("Your #1 symptom this month").font(.caption.bold()).foregroundStyle(.white.opacity(0.85))
                                    Text(verbatim: top.0.title).font(.title2.bold()).foregroundStyle(.white)
                                    Text(verbatim: String(format: L("%d days · tap to decode"), top.1)).font(.caption).foregroundStyle(.white.opacity(0.85))
                                }
                                Spacer()
                                Image(systemName: "chevron.right").foregroundStyle(.white)
                            }
                            .padding(18).background(Theme.sunset).clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                    ForEach(SymptomGroup.allCases) { g in
                        let items = list.filter { $0.group == g }
                        if !items.isEmpty {
                            Text(verbatim: g.title).font(.headline).padding(.leading, 4)
                            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                                ForEach(items) { s in
                                    Button { open(s) } label: {
                                        HStack(spacing: 10) {
                                            Text(s.emoji).font(.title2)
                                            Text(verbatim: s.title).font(.subheadline.weight(.semibold)).foregroundStyle(.white).lineLimit(2).multilineTextAlignment(.leading)
                                            Spacer(minLength: 0)
                                        }
                                        .padding(12).frame(maxWidth: .infinity, minHeight: 64, alignment: .leading)
                                        .background(Theme.cardColor).clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, 16).padding(.bottom, 24)
            }
            .background(Theme.bgGradient.ignoresSafeArea())
            .searchable(text: $search, prompt: "Search a symptom")
            .navigationTitle("Decoder")
        }
    }
}

/// "What's happening, what helps, when to see a doctor" + your own data.
struct SymptomDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var store: PeriStore
    let symptom: Symptom
    @State private var shareImage: Image?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(spacing: 8) {
                        Text(symptom.emoji).font(.system(size: 64))
                        Text(verbatim: symptom.title).font(.largeTitle.bold()).multilineTextAlignment(.center)
                        Text(verbatim: String(format: L("%@ in perimenopause"), L(symptom.common))).font(.subheadline.bold())
                            .padding(.horizontal, 12).padding(.vertical, 6).background(.white.opacity(0.18)).clipShape(Capsule())
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity).padding(.vertical, 24).background(Theme.sunset).clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))

                    let mine = store.daysWith(symptom.id)
                    if mine.0 > 0 {
                        HStack {
                            stat("\(mine.0)", L("days this month"))
                            stat(String(format: "%.1f", mine.1), L("avg intensity /3"))
                        }
                    }
                    section("What's happening", "sparkles") { Text(verbatim: L(symptom.why)) }
                    section("What often helps", "heart.fill") {
                        VStack(alignment: .leading, spacing: 8) {
                            ForEach(symptom.helps, id: \.self) { h in
                                HStack(alignment: .top, spacing: 8) {
                                    Image(systemName: "checkmark.circle.fill").foregroundStyle(Theme.secondary)
                                    Text(verbatim: L(h))
                                }
                            }
                        }
                    }
                    section("When to see a doctor", "stethoscope") { Text(verbatim: L(symptom.doctor)) }
                    Text("This is general information, not a diagnosis. Many conditions can cause similar symptoms, so talk to your doctor.")
                        .font(.caption2).foregroundStyle(.white.opacity(0.45))
                }
                .padding(16)
            }
            .background(Theme.bgGradient.ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } }
                ToolbarItem(placement: .primaryAction) {
                    if let img = shareImage {
                        ShareLink(item: img, preview: SharePreview(symptom.title, image: img)) { Image(systemName: "square.and.arrow.up") }
                    }
                }
            }
            .onAppear { shareImage = ShareCard.render(symptom: symptom) }
        }
    }

    private func stat(_ v: String, _ t: String) -> some View {
        VStack(spacing: 2) {
            Text(verbatim: v).font(.title.bold()).foregroundStyle(Theme.gradient)
            Text(verbatim: t).font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity).card()
    }

    private func section<C: View>(_ title: LocalizedStringKey, _ icon: String, @ViewBuilder _ c: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(title, systemImage: icon).font(.headline).foregroundStyle(Theme.secondary)
            c().font(.body).foregroundStyle(.white.opacity(0.92)).fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }
}

/// A pretty 9:16 card to share on Instagram / TikTok stories. Free on purpose (it markets the app).
enum ShareCard {
    @MainActor static func render(symptom: Symptom) -> Image? {
        let v = VStack(spacing: 28) {
            Spacer()
            Text(symptom.emoji).font(.system(size: 160))
            Text(verbatim: symptom.title).font(.system(size: 76, weight: .bold, design: .rounded)).multilineTextAlignment(.center)
            Text(verbatim: L("is a perimenopause symptom")).font(.system(size: 40, weight: .semibold))
            Text(verbatim: String(format: L("%@ in perimenopause"), L(symptom.common))).font(.system(size: 36, weight: .bold))
                .padding(.horizontal, 30).padding(.vertical, 14).background(.white.opacity(0.2)).clipShape(Capsule())
            Spacer()
            Text(verbatim: "Peri Decoder").font(.system(size: 34, weight: .bold))
            Text(verbatim: L("Decode your symptoms · free on the App Store")).font(.system(size: 26)).opacity(0.85)
        }
        .foregroundStyle(.white).multilineTextAlignment(.center)
        .padding(80).frame(width: 1080, height: 1920).background(Theme.sunset)
        let r = ImageRenderer(content: v); r.scale = 1
        return r.uiImage.map { Image(uiImage: $0) }
    }

    @MainActor static func render(store: PeriStore) -> Image? {
        let top = store.top(30).prefix(3)
        let v = VStack(alignment: .leading, spacing: 34) {
            Text(verbatim: L("My perimenopause month")).font(.system(size: 64, weight: .bold, design: .rounded))
            ForEach(Array(top.enumerated()), id: \.offset) { i, t in
                HStack(spacing: 24) {
                    Text(verbatim: "\(i + 1)").font(.system(size: 50, weight: .bold)).frame(width: 80, height: 80).background(.white.opacity(0.22)).clipShape(Circle())
                    Text(t.0.emoji).font(.system(size: 64))
                    VStack(alignment: .leading) {
                        Text(verbatim: t.0.title).font(.system(size: 48, weight: .bold))
                        Text(verbatim: String(format: L("%d days"), t.1)).font(.system(size: 32)).opacity(0.85)
                    }
                }
            }
            Text(verbatim: String(format: L("%d check-ins · %d-day streak"), store.range(30).filter { $0.1 != nil }.count, store.streak)).font(.system(size: 34, weight: .semibold)).opacity(0.9)
            Spacer()
            Text(verbatim: "Peri Decoder").font(.system(size: 34, weight: .bold))
            Text(verbatim: L("Decode your symptoms · free on the App Store")).font(.system(size: 26)).opacity(0.85)
        }
        .foregroundStyle(.white).padding(90).padding(.top, 140).frame(width: 1080, height: 1920, alignment: .topLeading).background(Theme.sunset)
        let r = ImageRenderer(content: v); r.scale = 1
        return r.uiImage.map { Image(uiImage: $0) }
    }
}
