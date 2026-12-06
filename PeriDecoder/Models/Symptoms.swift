import Foundation

enum SymptomGroup: String, CaseIterable, Identifiable {
    case body, sleep, mind, cycle, skin
    var id: String { rawValue }
    var title: String {
        switch self {
        case .body: return L("Body")
        case .sleep: return L("Heat & sleep")
        case .mind: return L("Mind & mood")
        case .cycle: return L("Cycle & intimacy")
        case .skin: return L("Skin, hair & more")
        }
    }
}

/// One symptom with its plain-language "decode". Educational content, not a diagnosis.
struct Symptom: Identifiable, Hashable {
    let id: String
    let name: String
    let emoji: String
    let group: SymptomGroup
    /// What may be happening (hormone link).
    let why: String
    /// What often helps.
    let helps: [String]
    /// When to see a doctor.
    let doctor: String
    /// How often it's reported in perimenopause (for the "you're not alone" line).
    let common: String

    var title: String { L(name) }
}

enum SymptomLibrary {
    static let all: [Symptom] = [
        Symptom(id: "hot_flashes", name: "Hot flashes", emoji: "🔥", group: .sleep,
                why: "Falling and swinging estrogen affects the brain's thermostat (the hypothalamus). It starts to read normal temperatures as \"too hot\" and quickly opens blood vessels and makes you sweat to cool down.",
                helps: ["Dress in layers and keep a cool drink nearby", "Notice triggers: alcohol, spicy food, caffeine, stress, hot rooms", "Slow breathing for a few minutes when a flash starts", "Ask your doctor about hormone therapy and non-hormonal options"],
                doctor: "If flashes disrupt your days or nights, or come with fever, weight loss or a racing heart, talk to your doctor.",
                common: "Up to 8 in 10 women"),
        Symptom(id: "night_sweats", name: "Night sweats", emoji: "💦", group: .sleep,
                why: "Night sweats are hot flashes that happen during sleep. They can wake you up and leave your sheets damp.",
                helps: ["Keep the bedroom cool, use breathable bedding", "Avoid alcohol and heavy meals late at night", "Keep a spare top by the bed", "Track them here to show your doctor"],
                doctor: "See a doctor if night sweats are drenching, frequent, or come with fever or unexplained weight loss.",
                common: "Very common"),
        Symptom(id: "insomnia", name: "Trouble sleeping", emoji: "🌙", group: .sleep,
                why: "Progesterone has a calming effect and estrogen helps regulate sleep. As both fluctuate, many women wake at 3–4 am or struggle to fall asleep, even without night sweats.",
                helps: ["Same bedtime and wake time every day", "Cool, dark room; screens off an hour before bed", "Limit caffeine after noon and alcohol in the evening", "CBT for insomnia (CBT-I) has strong evidence"],
                doctor: "If poor sleep lasts weeks and affects your days, or you snore loudly or stop breathing at night, see a doctor.",
                common: "About half of women"),
        Symptom(id: "fatigue", name: "Fatigue", emoji: "🪫", group: .body,
                why: "Broken sleep, hormone shifts and sometimes heavier periods (low iron) can leave you exhausted even after a full night.",
                helps: ["Protect your sleep first", "Gentle daily movement, even a 10-minute walk", "Eat regular meals with protein", "Ask for blood tests: iron, thyroid, vitamin D, B12"],
                doctor: "Persistent exhaustion deserves blood tests, since thyroid problems and anemia are common at this age.",
                common: "Very common"),
        Symptom(id: "brain_fog", name: "Brain fog", emoji: "🌫️", group: .mind,
                why: "Estrogen supports memory and focus in the brain. When it swings, many women notice forgetfulness, losing words, and trouble concentrating. It's usually temporary.",
                helps: ["Lists, reminders and one task at a time", "Sleep and exercise both improve focus", "Learn something new to keep the brain active", "Reduce alcohol"],
                doctor: "If memory problems are getting worse quickly or worry you or your family, see a doctor.",
                common: "Around 6 in 10 women"),
        Symptom(id: "anxiety", name: "Anxiety", emoji: "😰", group: .mind,
                why: "Hormone changes affect serotonin and GABA, the brain's calming messengers. Some women feel anxious for the first time in their life, or feel a sense of dread out of nowhere.",
                helps: ["Slow breathing: in for 4, out for 6", "Regular exercise and daylight", "Cut back on caffeine and alcohol", "Talk to someone: therapy (CBT) helps"],
                doctor: "If anxiety stops you from living normally, or you have panic attacks, talk to your doctor. If you ever think about harming yourself, seek urgent help.",
                common: "Very common"),
        Symptom(id: "mood_swings", name: "Mood swings", emoji: "🎢", group: .mind,
                why: "Estrogen and progesterone affect mood chemicals. When they rise and fall unpredictably, emotions can feel bigger and change faster.",
                helps: ["Track your mood here to spot patterns", "Sleep, movement and regular meals", "Tell the people close to you what's going on", "Therapy and support groups help"],
                doctor: "Talk to your doctor if mood changes affect your relationships or work.",
                common: "Very common"),
        Symptom(id: "irritability", name: "Irritability & rage", emoji: "😤", group: .mind,
                why: "Many women describe sudden anger or a very short fuse. Hormone swings, poor sleep and stress all add up.",
                helps: ["Pause and breathe before reacting", "Notice if it's worse on bad sleep nights", "Exercise is a great outlet", "Track it here and share the pattern with your doctor"],
                doctor: "If it's affecting your relationships or you feel out of control, talk to your doctor.",
                common: "Common"),
        Symptom(id: "low_mood", name: "Low mood", emoji: "🌧️", group: .mind,
                why: "The risk of depression goes up during perimenopause, especially if you've had depression or bad PMS before.",
                helps: ["Stay connected with friends", "Daylight and movement every day", "Keep doing things you enjoy", "Talking therapy"],
                doctor: "If low mood lasts more than two weeks, see a doctor. If you think about harming yourself, seek urgent help now.",
                common: "Common"),
        Symptom(id: "joint_pain", name: "Joint pain", emoji: "🦴", group: .body,
                why: "Estrogen helps control inflammation and keeps joints lubricated. Lower levels can bring aches and stiffness in hands, knees, hips and shoulders.",
                helps: ["Keep moving: walking, swimming, yoga", "Strength training 2–3 times a week", "Stretch in the morning", "Maintain a healthy weight"],
                doctor: "See a doctor if joints are swollen, red, hot, or if pain wakes you at night.",
                common: "About half of women"),
        Symptom(id: "palpitations", name: "Heart palpitations", emoji: "💓", group: .body,
                why: "Hormone changes can make your heartbeat feel fast, pounding or fluttering, sometimes during a hot flash.",
                helps: ["Cut back on caffeine and alcohol", "Slow breathing", "Stay hydrated", "Note when it happens to tell your doctor"],
                doctor: "Always get palpitations checked. Seek urgent care if they come with chest pain, fainting or breathlessness.",
                common: "Common"),
        Symptom(id: "headaches", name: "Headaches & migraine", emoji: "🤕", group: .body,
                why: "Falling estrogen can trigger headaches and migraines, which may get worse or change pattern in perimenopause.",
                helps: ["Track headaches next to your cycle", "Regular meals, water and sleep", "Limit alcohol", "Talk to your doctor about treatment"],
                doctor: "Seek urgent care for a sudden, severe headache or one with weakness, vision or speech changes.",
                common: "Common"),
        Symptom(id: "bloating", name: "Bloating", emoji: "🎈", group: .body,
                why: "Hormone shifts affect fluid retention and digestion, so many women feel puffy or bloated more often.",
                helps: ["Smaller meals, eat slowly", "Limit salt, fizzy drinks and very processed food", "Daily movement", "Note foods that make it worse"],
                doctor: "Persistent bloating every day for weeks should be checked by a doctor.",
                common: "Common"),
        Symptom(id: "weight_gain", name: "Belly weight gain", emoji: "⚖️", group: .body,
                why: "Lower estrogen shifts where the body stores fat, toward the belly. Muscle mass also declines with age, slowing metabolism.",
                helps: ["Strength training to keep muscle", "Protein at every meal", "Sleep well, since poor sleep increases cravings", "Less alcohol and sugary drinks"],
                doctor: "Talk to your doctor about weight, blood pressure, blood sugar and cholesterol checks.",
                common: "Very common"),
        Symptom(id: "breast_tenderness", name: "Breast tenderness", emoji: "🌸", group: .body,
                why: "Estrogen can spike in perimenopause, sometimes higher than before, which can make breasts sore and swollen.",
                helps: ["A well-fitting supportive bra", "Reduce caffeine", "Note where you are in your cycle"],
                doctor: "See a doctor for any new lump, skin change, nipple discharge or pain in one spot.",
                common: "Common"),
        Symptom(id: "dizziness", name: "Dizziness", emoji: "💫", group: .body,
                why: "Hormone changes can affect blood pressure, blood sugar and the inner ear, causing light-headed moments.",
                helps: ["Stand up slowly", "Drink enough water", "Don't skip meals"],
                doctor: "See a doctor if dizziness is frequent, or comes with fainting, chest pain or weakness.",
                common: "Less common"),
        Symptom(id: "irregular_periods", name: "Irregular periods", emoji: "📅", group: .cycle,
                why: "This is usually the first sign. Ovulation becomes less regular, so cycles get shorter, longer, or skip months.",
                helps: ["Log your period here every month", "Keep pads or a period cup handy", "Count cycle lengths to share with your doctor"],
                doctor: "See a doctor for bleeding after sex, between periods, or any bleeding after 12 months without a period.",
                common: "Almost everyone"),
        Symptom(id: "heavy_periods", name: "Heavy periods", emoji: "🩸", group: .cycle,
                why: "Without regular ovulation, the womb lining can build up more, leading to heavier or longer bleeding.",
                helps: ["Track how many days and how heavy", "Iron-rich foods", "Ask about treatment options"],
                doctor: "See a doctor if you soak a pad or tampon every 1–2 hours, pass large clots, or feel faint or tired (check for anemia).",
                common: "Common"),
        Symptom(id: "low_libido", name: "Low libido", emoji: "🥀", group: .cycle,
                why: "Hormone changes, tiredness, mood and vaginal dryness can all reduce desire.",
                helps: ["Talk with your partner", "Treat dryness, so sex isn't painful", "Sleep and stress both matter"],
                doctor: "Your doctor can help, so don't be shy about bringing it up.",
                common: "Common"),
        Symptom(id: "vaginal_dryness", name: "Vaginal dryness", emoji: "🍂", group: .cycle,
                why: "Lower estrogen thins and dries the tissue of the vagina and vulva. It tends to get worse over time without treatment.",
                helps: ["Vaginal moisturizers used regularly", "Lubricant during sex", "Local (vaginal) estrogen is very effective, so ask your doctor"],
                doctor: "Talk to your doctor: very effective treatments exist. See them about any bleeding or pain.",
                common: "About half of women"),
        Symptom(id: "bladder", name: "Bladder urgency", emoji: "🚻", group: .cycle,
                why: "Lower estrogen also affects the bladder and urethra, causing more urgency, leaks or infections.",
                helps: ["Pelvic floor exercises daily", "Don't cut back on water, but limit caffeine and fizzy drinks", "Go when you need to, not 'just in case'"],
                doctor: "See a doctor for burning, blood in urine, frequent infections or leaks that bother you.",
                common: "Common"),
        Symptom(id: "itchy_skin", name: "Itchy, dry skin", emoji: "🧴", group: .skin,
                why: "Estrogen helps skin hold moisture and make collagen. Lower levels can bring dryness, itching and even a crawling feeling.",
                helps: ["Fragrance-free moisturizer after showering", "Shorter, warm (not hot) showers", "Drink water"],
                doctor: "See a doctor for a rash, itching that wakes you, or skin changes that don't improve.",
                common: "Common"),
        Symptom(id: "hair_thinning", name: "Hair thinning", emoji: "💇‍♀️", group: .skin,
                why: "Hormone changes can make hair thinner on the head, and sometimes more on the chin or face.",
                helps: ["Gentle hair care, fewer tight styles", "Enough protein and iron", "Ask about iron and thyroid tests"],
                doctor: "Sudden hair loss or bald patches should be checked.",
                common: "Common"),
        Symptom(id: "tinnitus", name: "Ringing ears", emoji: "🔔", group: .skin,
                why: "Some women notice ringing or buzzing in the ears during the menopause transition.",
                helps: ["Background sound at night", "Protect your ears from loud noise"],
                doctor: "See a doctor if it's in one ear only, pulsing, or comes with hearing loss or dizziness.",
                common: "Less common"),
        Symptom(id: "dry_eyes", name: "Dry eyes", emoji: "👁️", group: .skin,
                why: "Hormones help produce tears, so dry, gritty or tired eyes are more common.",
                helps: ["Artificial tears", "Screen breaks every 20 minutes", "A humidifier helps"],
                doctor: "See a doctor or optician if your eyes are painful, red, or your vision changes.",
                common: "Common"),
        Symptom(id: "burning_mouth", name: "Burning mouth", emoji: "👄", group: .skin,
                why: "A burning or metallic taste in the mouth can appear with hormone changes.",
                helps: ["Sip cold water", "Avoid spicy and acidic foods", "Mention it to your dentist"],
                doctor: "See a doctor or dentist if it lasts more than a few weeks.",
                common: "Less common"),
        Symptom(id: "electric_shocks", name: "Electric shock feeling", emoji: "⚡️", group: .skin,
                why: "Some women feel a brief zap under the skin, often just before a hot flash. It's thought to be linked to the nervous system's response to hormone changes.",
                helps: ["Track if it comes before hot flashes", "Stay hydrated"],
                doctor: "See a doctor if you also have numbness, weakness or pins and needles that don't go away.",
                common: "Less common"),
    ]

    static func symptom(_ id: String) -> Symptom? { all.first { $0.id == id } }
    static let quick = ["hot_flashes", "night_sweats", "insomnia", "fatigue", "brain_fog", "anxiety", "mood_swings", "irritability", "joint_pain", "headaches", "bloating", "palpitations"]
}

/// Things that can make symptoms worse or better.
enum Trigger: String, CaseIterable, Identifiable, Codable {
    case caffeine, alcohol, stress, sugar, spicy, badSleep, exercise
    var id: String { rawValue }
    var title: String {
        switch self {
        case .caffeine: return L("Caffeine"); case .alcohol: return L("Alcohol"); case .stress: return L("Stress")
        case .sugar: return L("Sugar"); case .spicy: return L("Spicy food"); case .badSleep: return L("Bad night"); case .exercise: return L("Exercise")
        }
    }
    var emoji: String {
        switch self { case .caffeine: return "☕️"; case .alcohol: return "🍷"; case .stress: return "😵‍💫"; case .sugar: return "🍩"; case .spicy: return "🌶️"; case .badSleep: return "🥱"; case .exercise: return "🏃‍♀️" }
    }
}
