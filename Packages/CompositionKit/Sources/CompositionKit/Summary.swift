import Foundation
import NaturalLanguage

/// What the on-device language model may say about the example (spec 05 Hikâye 9, FR-025, Constitution 2.1.0 IV).
/// Built only from the lines the card shows, so a hidden line can never reach the summary. Pure and deterministic.
public struct ExampleSummaryInput: Codable, Sendable, Hashable {
    /// "tr" or "en".
    public var language: String
    /// Card facts as "topic.value" (e.g. "light.left", "color.warmVivid", "subject.person.fills"), in card order.
    public var facts: [String]

    public init(language: String, facts: [String]) {
        self.language = language
        self.facts = facts
    }

    /// From the card's reading: each shown phrase key becomes one fact.
    public init(reading: ExampleReading, language: String) {
        let prefix = "reading."
        let facts = reading.lines.flatMap(\.phraseKeys).compactMap { $0.hasPrefix(prefix) ? String($0.dropFirst(prefix.count)) : nil }
        self.init(language: language == "tr" ? "tr" : "en", facts: facts)
    }

    public var isEmpty: Bool { facts.isEmpty }

    /// The model's instructions (FR-031: built in, not shown to the user). English works best with the
    /// system model; the answer language is asked for explicitly.
    public var instructions: String {
        """
        You describe how a photo was taken, for someone who knows nothing about photography.
        Use only the facts you are given. Never add anything that is not in the facts.
        Rules:
        - Write in \(languageName). Write two or three sentences, never more; join related facts in one sentence. At most \(SummaryChecker.maxWords) words in total.
        - Mention where the subject is, or left and right, only when a fact says so.
        - No numbers or digits. No technical settings.
        - \(namingRule)
        - Do not tell the reader what to do. Describe the photo.
        - Left and right are as seen by the photographer.
        - Answer with the description only.
        """
    }

    /// The subject may be named only as a fact names it (spec 11 "Konunun adı").
    var namingRule: String {
        let say = "Say \"the subject\"\(language == "tr" ? " (\"konu\")" : "") or, if a fact says person, \"the person\"\(language == "tr" ? " (\"kişi\")" : "")"
        if facts.contains(where: { $0.hasPrefix("name.") }) {
            return "Name what the subject is only with the word a fact gives; name nothing else. Otherwise \(say.prefix(1).lowercased() + say.dropFirst())."
        }
        return "Do not name what the subject is (no cup, coffee, food, plate, flower). \(say)."
    }

    /// The facts in plain English, one per line.
    public var prompt: String {
        "Facts about the photo:\n" + facts.map { "- " + (Self.describe($0) ?? $0) }.joined(separator: "\n")
    }

    var languageName: String { language == "tr" ? "Turkish" : "English" }

    static func describe(_ fact: String) -> String? {
        switch fact {
        case "light.left": "Light comes from the left."
        case "light.right": "Light comes from the right."
        case "light.front": "Light comes from the front, from the photographer's side."
        case "light.back": "Light comes from behind the subject (backlight)."
        case "light.top": "Light comes from above."
        case "light.soft": "The light is soft; shadow edges are gentle."
        case "light.hard": "The light is hard; shadow edges are sharp."
        case "tone.bright": "The photo is bright overall."
        case "tone.dark": "The photo is dark overall."
        case "tone.balanced": "The brightness is balanced, neither bright nor dark."
        case "shadows.deep": "Shadows are deep."
        case "shadows.soft": "Shadows are light and open."
        case "color.mono": "The photo is black and white."
        case "angle.topDown": "Shot from directly above (top-down)."
        case "angle.angled": "Shot from an angle, looking down a little."
        case "angle.eyeLevel": "Shot at eye level."
        case "subject.person.fills", "subject.object.fills": "The \(subjectWord(fact)) fills most of the frame."
        case "subject.person.small", "subject.object.small": "The \(subjectWord(fact)) is small in the frame."
        case let f where f.hasPrefix("people."):
            f == "people.crowd" ? "A crowd of people." : "\(Self.number(f) ?? "one") \(f == "people.1" ? "person" : "people") in the photo."
        case "framing.close": "A close-up: head and shoulders."
        case "framing.half": "Framed from the waist up."
        case "framing.full": "The whole body is in the frame."
        case "posture.standing", "posture.group.standing": "Standing."
        case "posture.sitting", "posture.group.sitting": "Sitting."
        case "facing.front": "The body faces the camera."
        case "facing.half": "The body is half turned to the side."
        case "facing.side": "The body is turned to the side."
        case "gaze.camera": "Looking at the camera."
        case "gaze.left": "Looking to the left."
        case "gaze.right": "Looking to the right."
        case "eyes.upperThird": "The eyes are on the upper third of the frame."
        case "eyes.middle": "The eyes are in the middle of the frame."
        case let f where f.hasPrefix("name."): "The subject is: \(f.dropFirst("name.".count))."
        case "lens.wide", "lens.switched.wide": "Shot with the wide lens."
        case "lens.normal": "Shot with the normal lens."
        case "lens.close", "lens.switched.close": "Shot with the close-up (telephoto) lens."
        case "distance.veryClose": "Shot from very close."
        case "distance.far": "Shot from far away."
        case let f where f.hasPrefix("distance."): "Shot from about \(Self.number(f) ?? "a few") steps away."
        case "height.knee": "The camera was at knee height, looking up a little."
        case "height.waist": "The camera was at waist height."
        case "height.eye": "The camera was at eye level."
        case "height.above": "The camera was above the person, looking down."
        case "background.blurred": "The background is blurred."
        case "tilt": "The frame is deliberately tilted."
        case "lightType.golden": "Sunset (golden hour) light."
        case "lightType.window": "Window light."
        case "lightType.overcast": "Overcast or shade: soft daylight."
        case "lightType.night": "Night, artificial light."
        case "lightType.flash": "Shot with flash."
        case "face.left": "The left side of the face is lit."
        case "face.right": "The right side of the face is lit."
        case "face.deep": "One side of the face is in deep shadow."
        case let f where f.hasPrefix("color."):
            colorDescription(String(f.dropFirst("color.".count)))
        case let f where f.hasPrefix("subject.at."):
            placeDescription(String(f.dropFirst("subject.at.".count)))
        default: nil
        }
    }

    /// "distance.3" → "three": the summary must not contain digits (FR-027), so the prompt has none either.
    static func number(_ fact: String) -> String? {
        guard let n = Int(fact.split(separator: ".").last ?? "") else { return nil }
        let words = ["zero", "one", "two", "three", "four", "five", "six", "seven", "eight"]
        return words.indices.contains(n) ? words[n] : nil
    }

    static func subjectWord(_ fact: String) -> String { fact.hasPrefix("subject.person") ? "person" : "subject" }

    static func colorDescription(_ v: String) -> String {
        let warmth = v.hasPrefix("warm") ? "warm" : v.hasPrefix("cool") ? "cool" : "natural"
        let vivid = v.hasSuffix("Vivid") ? " and vivid" : v.hasSuffix("Muted") ? " and muted" : ""
        return "Colors are \(warmth)\(vivid)."
    }

    static func placeDescription(_ v: String) -> String {
        switch v {
        case "center": "The subject is in the middle of the frame."
        case "upper": "The subject is in the upper part of the frame."
        case "lower": "The subject is in the lower part of the frame."
        default: "The subject is on the \(v) side of the frame."
        }
    }
}

/// Checks a generated summary before it is shown (spec 05 FR-026, FR-027). Deterministic, no model needed.
/// A word that describes light, color, tone, angle or place is only allowed when a fact supports it, so the
/// summary can neither contradict the card nor talk about a line the card hid.
public enum SummaryChecker {
    public static let maxWords = 45
    public static let maxSentences = 3

    public enum Problem: Sendable, Hashable {
        case empty
        case tooLong
        case tooManySentences
        case wrongLanguage
        case hasDigits
        /// A word no fact supports, e.g. "sağdan" when the light comes from the left.
        case unsupported(String)
        /// Names what the subject is (cup, food, person…) although the reading does not know it.
        case namesSubject(String)
    }

    public static func problems(_ text: String, input: ExampleSummaryInput) -> [Problem] {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [.empty] }
        var out: [Problem] = []
        let words = tokens(trimmed, language: input.language)
        if words.count > maxWords { out.append(.tooLong) }
        if sentenceCount(trimmed) > maxSentences { out.append(.tooManySentences) }
        if trimmed.contains(where: \.isNumber) { out.append(.hasDigits) }
        if !isLanguage(trimmed, input.language) { out.append(.wrongLanguage) }

        let facts = Set(input.facts)
        let lexicon = input.language == "tr" ? Lexicon.turkish : Lexicon.english
        for (phrase, supporters) in lexicon where contains(words, phrase) {
            if !supporters.contains(where: { s in facts.contains { $0 == s || $0.hasPrefix(s) } }) {
                out.append(.unsupported(phrase.joined(separator: " ")))
            }
        }
        let allowed = Lexicon.allowedNouns(facts: facts, language: input.language)
        for noun in Lexicon.namedSubjects(in: words, language: input.language) where !allowed.contains(noun) {
            out.append(.namesSubject(noun))
        }
        return out
    }

    public static func isAcceptable(_ text: String, input: ExampleSummaryInput) -> Bool {
        problems(text, input: input).isEmpty
    }

    // MARK: - Text helpers

    static func tokens(_ text: String, language: String) -> [String] {
        let lower = text.lowercased(with: Locale(identifier: language == "tr" ? "tr_TR" : "en_US"))
        return lower.split { !($0.isLetter || $0 == "'" || $0 == "’") }.map(String.init)
    }

    static func sentenceCount(_ text: String) -> Int {
        let tokenizer = NLTokenizer(unit: .sentence)
        tokenizer.string = text
        return tokenizer.tokens(for: text.startIndex..<text.endIndex).count
    }

    static func isLanguage(_ text: String, _ language: String) -> Bool {
        let recognizer = NLLanguageRecognizer()
        recognizer.languageConstraints = [.turkish, .english]
        recognizer.processString(text)
        let expected: NLLanguage = language == "tr" ? .turkish : .english
        return recognizer.dominantLanguage == expected
    }

    static func contains(_ words: [String], _ phrase: [String]) -> Bool {
        guard !phrase.isEmpty, words.count >= phrase.count else { return false }
        for i in 0...(words.count - phrase.count) where Array(words[i..<(i + phrase.count)]) == phrase { return true }
        return false
    }

    /// Word (or phrase) → facts any one of which allows it. A supporter ending in "." matches by prefix
    /// ("color.warm" covers "color.warmVivid").
    enum Lexicon {
        static func entries(_ list: [([String], [String])]) -> [([String], [String])] {
            list.flatMap { words, supporters in words.map { ($0.split(separator: " ").map(String.init), supporters) } }
        }

        static let left = ["light.left", "subject.at.left"], right = ["light.right", "subject.at.right"]
        static let soft = ["light.soft", "shadows.soft"], dark = ["tone.dark", "shadows.deep"]

        static let turkish = entries([
            // "-dan/-den" says where light comes from, never where the subject is.
            (["soldan", "solundan", "sol taraftan"], ["light.left"]),
            (["sağdan", "sağından", "sağ taraftan"], ["light.right"]),
            (["sol", "solda", "sola", "soluna", "solunda", "soldaki"], left),
            (["sağ", "sağda", "sağa", "sağına", "sağında", "sağdaki"], right),
            (["arkadan", "arkasından", "ters ışık", "ters ışıkta"], ["light.back"]),
            (["önden", "önünden"], ["light.front"]),
            (["tepeden", "yukarıdan", "üstten"], ["light.top", "angle.topDown", "height.above"]),
            (["kuşbakışı"], ["angle.topDown"]),
            (["göz hizası", "göz hizasında", "göz hizasından"], ["angle.eyeLevel", "height.eye"]),
            (["eğik", "eğimli", "açılı", "çapraz"], ["angle.angled", "tilt"]),
            // "From below" only when the camera height says so (spec 11); the angle reading has none.
            (["aşağıdan", "alttan", "aşağıdan bakılarak"], ["height.knee", "height.waist"]),
            (["bulanık", "flu"], ["background.blurred"]),
            (["gün batımı", "gün batımında", "altın saat"], ["lightType.golden"]),
            (["pencere", "pencereden"], ["lightType.window"]),
            (["bulutlu", "gölgede"], ["lightType.overcast"]),
            (["flaş", "flaşla"], ["lightType.flash"]),
            (["gece"], ["lightType.night"]),
            (["sıcak"], ["color.warm"]),
            (["soğuk", "serin"], ["color.cool"]),
            (["canlı"], ["color.warmVivid", "color.coolVivid", "color.naturalVivid"]),
            (["soluk"], ["color.warmMuted", "color.coolMuted", "color.naturalMuted"]),
            (["siyah beyaz", "siyah-beyaz"], ["color.mono"]),
            (["yumuşak"], soft),
            (["sert"], ["light.hard"]),
            (["aydınlık", "parlak"], ["tone.bright"]),
            (["karanlık", "loş"], dark),
            (["derin"], ["shadows.deep"]),
        ])

        static let english = entries([
            (["from the left"], ["light.left"]),
            (["from the right"], ["light.right"]),
            (["left"], left),
            (["right"], right),
            (["behind", "backlit", "backlight", "backlighting"], ["light.back"]),
            (["from the front", "front light", "frontal"], ["light.front"]),
            (["above", "overhead", "from the top"], ["light.top", "angle.topDown", "height.above"]),
            (["top down", "bird's eye", "bird’s eye"], ["angle.topDown"]),
            (["eye level"], ["angle.eyeLevel", "height.eye"]),
            (["angled", "an angle"], ["angle.angled"]),
            (["tilted"], ["angle.angled", "tilt"]),
            (["from below", "low angle", "looking up"], ["height.knee", "height.waist"]),
            (["blurred", "blurry"], ["background.blurred"]),
            (["sunset", "golden hour"], ["lightType.golden"]),
            (["window"], ["lightType.window"]),
            (["overcast", "cloudy", "shade"], ["lightType.overcast"]),
            (["flash"], ["lightType.flash"]),
            (["night"], ["lightType.night"]),
            (["warm"], ["color.warm"]),
            (["cool", "cold"], ["color.cool"]),
            (["vivid", "vibrant", "saturated"], ["color.warmVivid", "color.coolVivid", "color.naturalVivid"]),
            (["muted", "faded"], ["color.warmMuted", "color.coolMuted", "color.naturalMuted"]),
            (["black and white", "monochrome"], ["color.mono"]),
            (["soft", "gentle"], soft),
            (["hard", "harsh"], ["light.hard"]),
            (["bright"], ["tone.bright"]),
            (["dark", "dim", "moody"], dark),
            (["deep"], ["shadows.deep"]),
        ])

        /// Turkish: matched by word start, so suffixed forms ("fincanı", "tabakta") are caught; a few look-alike
        /// words are let through ("kahverengi" is a color). English: the word or its plural.
        static let turkishNouns = ["fincan", "kahve", "latte", "tabak", "yemek", "pasta", "çiçek", "içecek",
                                   "bardak", "kupa", "kadın", "adam", "erkek"]
        static let turkishLookAlikes = ["kahverengi", "adamakıllı"]
        static let englishNouns = ["cup", "coffee", "latte", "plate", "food", "cake", "dessert", "flower", "drink",
                                   "mug", "glass", "woman", "women", "man", "men", "girl", "boy"]

        /// Nouns a "name." fact allows (spec 11): the card says "Fincan", so the summary may too.
        static let turkishNames: [String: [String]] = ["cup": ["fincan", "kahve", "kupa", "latte"], "drink": ["içecek", "bardak"],
                                                       "food": ["yemek", "tabak"], "dessert": ["pasta"], "flower": ["çiçek"]]
        static let englishNames: [String: [String]] = ["cup": ["cup", "coffee", "mug", "latte"], "drink": ["drink", "glass"],
                                                       "food": ["food", "plate"], "dessert": ["cake", "dessert"], "flower": ["flower"]]

        static func allowedNouns(facts: Set<String>, language: String) -> Set<String> {
            let table = language == "tr" ? turkishNames : englishNames
            return Set(facts.filter { $0.hasPrefix("name.") }.flatMap { table[String($0.dropFirst("name.".count))] ?? [] })
        }

        static func namedSubjects(in words: [String], language: String) -> [String] {
            if language == "tr" {
                return turkishNouns.filter { noun in
                    words.contains { $0.hasPrefix(noun) && !turkishLookAlikes.contains(where: $0.hasPrefix) }
                }
            }
            return englishNouns.filter { noun in words.contains { $0 == noun || $0 == noun + "s" || $0 == noun + "es" } }
        }
    }
}
