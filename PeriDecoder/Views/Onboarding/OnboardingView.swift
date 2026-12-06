import SwiftUI

/// Welcome → 9-question "Could it be perimenopause?" quiz → result → name & reminder → paywall.
struct OnboardingView: View {
    @AppStorage("hasCompletedOnboarding") private var done = false
    @EnvironmentObject var store: PeriStore
    @EnvironmentObject var reminders: ReminderManager
    @State private var step = 0
    @State private var age = 2
    @State private var answers: [Int] = Array(repeating: -1, count: Quiz.questions.count)
    @State private var paywall = false

    private var qCount: Int { Quiz.questions.count }
    private var resultStep: Int { qCount + 2 }
    private var score: Int { Quiz.score(age: age, answers: answers) }

    var body: some View {
        ZStack {
            Theme.bgGradient.ignoresSafeArea()
            VStack(spacing: 0) {
                if step > 0 && step < resultStep {
                    ProgressView(value: Double(step), total: Double(resultStep)).tint(Theme.primary).padding(.horizontal, 24).padding(.top, 10)
                }
                Group {
                    if step == 0 { welcome }
                    else if step == 1 { ageStep }
                    else if step < resultStep { question(step - 2) }
                    else if step == resultStep { result }
                    else { personal }
                }
                .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity), removal: .opacity))
                Spacer(minLength: 0)
                if step == 0 || step >= resultStep {
                    PrimaryButton(title: step == 0 ? "Take the 1-minute quiz" : (step == resultStep ? "Start decoding my symptoms" : "Continue"), icon: "sparkles") { next() }
                        .padding(24)
                }
            }
            .animation(.snappy, value: step)
        }
        .fullScreenCover(isPresented: $paywall, onDismiss: { done = true }) { PaywallView() }
        .onAppear {
            let a = ProcessInfo.processInfo.arguments
            if let i = a.firstIndex(of: "-step"), i + 1 < a.count, let s = Int(a[i + 1]) {
                step = s; if s >= resultStep { answers = [2, 2, 1, 2, 2, 1, 2, 1, 1] }
            }
        }
    }

    private func next() {
        if step == resultStep { store.quiz = QuizResult(score: score, age: Quiz.ages[age].1) }
        if step > resultStep { paywall = true; return }
        step += 1
    }

    private var welcome: some View {
        VStack(spacing: 22) {
            Spacer()
            ZStack {
                Circle().fill(Theme.sunset).frame(width: 150, height: 150).blur(radius: 30).opacity(0.7)
                Text("🌸").font(.system(size: 96))
            }
            Text("Is it perimenopause… or just me?").font(.largeTitle.bold()).multilineTextAlignment(.center)
            Text("Hot flashes, 3 am wake-ups, brain fog, rage, achy joints. Decode what your body is telling you and walk into your doctor's office with proof.")
                .font(.body).foregroundStyle(.white.opacity(0.8)).multilineTextAlignment(.center)
            HStack(spacing: 16) {
                pill("🔍", "Decode 26 symptoms")
                pill("📈", "Spot patterns")
                pill("📋", "Doctor report")
            }
            Spacer()
        }
        .padding(.horizontal, 26)
    }
    private func pill(_ e: String, _ t: LocalizedStringKey) -> some View {
        VStack(spacing: 6) { Text(e).font(.title); Text(t).font(.caption.bold()).multilineTextAlignment(.center) }
            .frame(maxWidth: .infinity).padding(.vertical, 12).background(Theme.cardColor).clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private var ageStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("How old are you?").font(.title.bold()).padding(.top, 30)
            ForEach(Quiz.ages.indices, id: \.self) { i in
                choice(L(Quiz.ages[i].0), selected: age == i) { age = i; DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { step += 1 } }
            }
        }
        .padding(.horizontal, 24)
    }

    private func question(_ i: Int) -> some View {
        let q = Quiz.questions[i]
        return VStack(alignment: .leading, spacing: 14) {
            Text(q.0).font(.system(size: 54)).padding(.top, 24)
            Text(verbatim: L(q.1)).font(.title2.bold())
            ForEach(0..<3) { k in
                choice([L("Often"), L("Sometimes"), L("Rarely or never")][k], selected: answers[i] == 2 - k) {
                    answers[i] = 2 - k
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { step += 1 }
                }
            }
            if step > 1 {
                Button { step -= 1 } label: { Label("Back", systemImage: "chevron.left").font(.subheadline) }.padding(.top, 6)
            }
        }
        .padding(.horizontal, 24)
    }

    private func choice(_ t: String, selected: Bool, _ a: @escaping () -> Void) -> some View {
        Button(action: a) {
            HStack {
                Text(verbatim: t).font(.headline)
                Spacer()
                Image(systemName: selected ? "checkmark.circle.fill" : "circle").foregroundStyle(selected ? Theme.primary : .white.opacity(0.3))
            }
            .padding(18).background(selected ? Theme.primary.opacity(0.22) : Theme.cardColor).clipShape(RoundedRectangle(cornerRadius: 18))
        }
        .buttonStyle(.plain)
    }

    private var result: some View {
        VStack(spacing: 18) {
            Text("Your result").font(.headline).foregroundStyle(.secondary).padding(.top, 24)
            ZStack {
                Circle().fill(Theme.sunset).frame(width: 190, height: 190)
                VStack(spacing: 0) {
                    Text(verbatim: "\(score)%").font(.system(size: 54, weight: .bold, design: .rounded))
                    Text("match").font(.subheadline.bold()).opacity(0.85)
                }
                .foregroundStyle(.white)
            }
            Text(verbatim: Quiz.title(score)).font(.title.bold()).multilineTextAlignment(.center)
            Text(verbatim: Quiz.detail(score)).font(.body).foregroundStyle(.white.opacity(0.82)).multilineTextAlignment(.center)
            let top = Quiz.questions.indices.filter { answers[$0] == 2 }.prefix(4)
            if !top.isEmpty {
                FlowLayout(spacing: 8) {
                    ForEach(Array(top), id: \.self) { i in
                        Text(verbatim: "\(Quiz.questions[i].0) \(L(Quiz.questions[i].2))").font(.subheadline.weight(.semibold))
                            .padding(.horizontal, 12).padding(.vertical, 7).background(Theme.cardColor).clipShape(Capsule())
                    }
                }
            }
            Text("This quiz is not a diagnosis. Only a healthcare professional can confirm perimenopause.")
                .font(.caption2).foregroundStyle(.white.opacity(0.5)).multilineTextAlignment(.center)
        }
        .padding(.horizontal, 24)
    }

    private var personal: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Let's make it yours").font(.title.bold()).padding(.top, 30)
            TextField("Your first name (optional)", text: $store.name)
                .padding(16).background(Theme.cardColor).clipShape(RoundedRectangle(cornerRadius: 16))
            Toggle(isOn: Binding(get: { reminders.enabled }, set: { if $0 { reminders.requestAndEnable() } else { reminders.enabled = false } })) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Daily check-in reminder").font(.headline)
                    Text("20 seconds a day is all it takes to see your patterns.").font(.caption).foregroundStyle(.secondary)
                }
            }
            .padding(16).background(Theme.cardColor).clipShape(RoundedRectangle(cornerRadius: 16))
            .tint(Theme.primary)
        }
        .padding(.horizontal, 24)
    }
}

enum Quiz {
    static let ages: [(String, Int)] = [("Under 38", 35), ("38–42", 40), ("43–47", 45), ("48–52", 50), ("53–57", 55), ("58+", 60)]
    /// emoji, question, short label
    static let questions: [(String, String, String)] = [
        ("📅", "Have your periods changed (shorter, longer, heavier, or skipping)?", "Cycle changes"),
        ("🔥", "Do you get sudden waves of heat or sweat at night?", "Hot flashes"),
        ("🌙", "Do you wake up at 3–4 am and can't get back to sleep?", "Sleep"),
        ("🌫️", "Do you forget words or lose your train of thought?", "Brain fog"),
        ("😤", "Do you feel anxious, irritable or rage-y more than you used to?", "Mood"),
        ("🦴", "Do your joints ache or feel stiff, especially in the morning?", "Achy joints"),
        ("🪫", "Do you feel exhausted even after a full night's sleep?", "Fatigue"),
        ("💓", "Do you notice your heart racing or fluttering out of nowhere?", "Palpitations"),
        ("🥀", "Has your sex drive dropped, or do you notice dryness?", "Libido"),
    ]
    static func score(age: Int, answers: [Int]) -> Int {
        let sum = answers.map { max(0, $0) }.reduce(0, +)
        let base = Double(sum) / Double(questions.count * 2) * 85
        let ageBonus = [0.0, 8, 15, 15, 10, 5][age]
        return min(98, Int((base + ageBonus).rounded()))
    }
    static func title(_ s: Int) -> String {
        s >= 60 ? L("Your symptoms strongly match perimenopause") : (s >= 35 ? L("You have several common signs") : L("A few signs, worth keeping an eye on"))
    }
    static func detail(_ s: Int) -> String {
        s >= 60 ? L("You're not crazy and you're not alone. Tracking your symptoms for a few weeks gives you and your doctor the full picture.")
            : (s >= 35 ? L("Many women notice these changes years before their periods stop. Tracking helps you see what's really going on.")
                : L("Track how you feel for a few weeks to see if a pattern shows up."))
    }
}
