// Writes the word pools and the lists of nonsense-words/index.html (between its two pairs of markers).
//   swift tools/nonsense.swift        (from the root of this repo, on a Mac; needs ../Tilewell for the real words)
// A made-up word is kept only if neither it nor anything it could sound like is a word, a name or rude.
import AppKit

let root = FileManager.default.currentDirectoryPath
let page = root + "/nonsense-words/index.html"

// MARK: what counts as a real word

let names = Set(try! String(contentsOfFile: "/usr/share/dict/propernames", encoding: .utf8).lowercased().split(separator: "\n").map(String.init))
let checker = NSSpellChecker.shared
precondition(checker.availableLanguages.contains("en_US") || checker.availableLanguages.contains("en"), "no English spelling checker")
func passes(_ w: String) -> Bool { checker.checkSpelling(of: w, startingAt: 0, language: "en_US", wrap: false, inSpellDocumentWithTag: 0, wordCount: nil).location == NSNotFound }
var known: [String: Bool] = [:]
func isReal(_ w: String) -> Bool {
    if let k = known[w] { return k }
    let r = names.contains(w) || passes(w) || passes(w.prefix(1).uppercased() + w.dropFirst())
    known[w] = r
    return r
}

let rude = Set("""
ass tit tits titt sex sexx damn hell crap slut shit shite shits shat shart fuck fucks fuk fug feck frig cunt dick dicks cock cocks piss porn nazi rape \
fag fags fagg whore hoe bitch boob boobs butt butts fart poo poop kkk wtf dyke dike homo gook wop wog spic spick nig nigg niger paki coon kike tard turd turds pimp \
suck sucks cum come cums jap gyp yid fap vag jizz jiz skank spunk wank twat thot poon chink chode milf slag prat yob yobs snot puke pube pubes penis dong dongs schlong \
prick pricks bong crack smack mong mongs clit clits nad nads leb lebs zog heb hebe heeb jeet jeets nork norks spaz spas gimp poof poofs arse smeg minge \
fud pud gash skag cack kack bint lez lezz tranny quim muff tush jism choad coke meth pog scrote herp fanny fuke fape preg pron fack fock fick shet shid gunt munt knob knobs hump bonk bosh
""".split(whereSeparator: \.isWhitespace).map(String.init))

// MARK: other spellings of the same sound

let onsetAlt: [String: [String]] = ["c": ["c", "k", "ch"], "k": ["k", "c", "ch"], "f": ["f", "ph"], "j": ["j", "g"], "r": ["r", "wr", "rh"], "n": ["n", "kn", "gn"],
    "s": ["s", "c", "sc", "ps"], "w": ["w", "wh"], "wh": ["wh", "w"], "h": ["h", "wh"], "z": ["z", "x"], "g": ["g", "gh", "gu"], "sh": ["sh", "ch", "s"],
    "sk": ["sk", "sc", "sch"], "sc": ["sc", "sk", "sch"], "cl": ["cl", "kl"], "cr": ["cr", "kr", "chr"], "fl": ["fl", "phl"], "fr": ["fr", "phr"]]
let er = ["er_", "ir_", "ur_", "ear_", "or_", "er_e", "ur_e"]
/// "_" is where the consonants after the vowel go ("a_e" with "t" is "ate").
let vowelAlt: [String: [String]] = [
    "a": ["a_", "au_"], "e": ["e_", "ea_", "ai_", "ie_"], "i": ["i_", "y_", "ui_"], "o": ["o_", "au_", "aw_", "ou_"], "u": ["u_", "oo_"],
    "a_e": ["a_e", "ai_", "ay_", "ei_", "ea_", "ey_", "eigh_"], "ai": ["a_e", "ai_", "ay_", "ei_", "ea_", "ey_", "eigh_"], "ay": ["ay_", "ai_", "ey_", "eigh_", "ei_", "e_"],
    "ee": ["ee_", "ea_", "e_e", "ie_", "ei_", "i_e", "e_"], "i_e": ["i_e", "igh_", "y_", "ie_", "y_e", "i_", "eigh_"],
    "oa": ["oa_", "o_e", "ow_", "oe_", "o_", "ou_"], "o_e": ["oa_", "o_e", "ow_", "oe_", "o_", "ou_"], "u_e": ["u_e", "oo_", "ue_", "ew_", "ui_", "ou_", "o_e"],
    "ar": ["ar_", "ear_", "ar_e"], "or": ["or_", "ore_", "oar_", "our_", "oor_", "ar_", "aur_", "or_e"], "er": er, "ir": er, "ur": er]
let codaAlt: [String: [String]] = ["b": ["b", "bb", "be"], "d": ["d", "dd", "de", "ed"], "g": ["g", "gg", "gue"], "m": ["m", "mm", "mb", "mn", "me"], "n": ["n", "nn", "ne", "gn"],
    "p": ["p", "pp", "pe"], "t": ["t", "tt", "te", "bt", "ght"], "k": ["k", "ck", "ke", "c", "que", "ch"], "ck": ["ck", "k", "c", "ke", "que"], "x": ["x", "xe", "cks", "ks", "cs", "kes"],
    "l": ["l", "ll", "le"], "f": ["f", "ff", "fe", "ph", "gh"], "st": ["st", "ste", "ssed", "sed", "ced"], "ft": ["ft", "ffed", "fed", "ghed"], "nd": ["nd", "nned", "ned"],
    "nk": ["nk", "nc", "nque"], "ng": ["ng", "ngue"], "sk": ["sk", "sc", "sque"], "lk": ["lk", "lc"], "th": ["th", "the"], "mp": ["mp", "mpe"], "nt": ["nt", "nte"]]

/// Said like a common word whose spelling breaks the rules above (gone, won, ton, son, some, come, done, none, tongue, young, monk, front, month, what, rough, tough).
let irregular: Set<String> = ["gon", "wun", "tun", "sun", "sum", "cum", "dun", "nun", "tung", "yung", "munk", "frunt", "munth", "wot", "ruf", "tuf"]

func spell(_ o: String, _ v: String, _ c: String) -> String { o + v.replacingOccurrences(of: "_", with: c) }
func soundsReal(_ o: String, _ v: String, _ c: String) -> Bool {
    if irregular.contains(o + v + c) { return true }
    for a in onsetAlt[o] ?? [o] { for b in vowelAlt[v]! { for d in codaAlt[c] ?? [c] {
        if v.count == 1 && ["be", "de", "me", "ne", "pe", "te", "le", "fe", "ke", "kes"].contains(d) { continue }  // that e would make the vowel long
        let w = spell(a, b, d)
        if rude.contains(w) || isReal(w) { return true }
    } } }
    return false
}

// MARK: patterns

let singles = "b c d f g h j k l m n p r s t v w y z".split(separator: " ").map(String.init)
let blends = "bl br cl cr dr fl fr gl gr pl pr sc sk sl sm sn sp st sw tr tw".split(separator: " ").map(String.init)
let ends = "b d g m n p t x".split(separator: " ").map(String.init)

/// Only spellings a beginner can read one way: c and sc before a, o, u; k and sk before e, i; no g before e, i; no w before a, o, ar, or.
func readable(_ o: String, _ v: String) -> Bool {
    let front = "ei".contains(v.first!)
    if o == "c" || o == "sc" { return !front }
    if o == "k" || o == "sk" { return front }
    if o == "g" { return !front }
    if o.hasSuffix("w") { return !["a", "o", "ar", "or", "u", "u_e"].contains(v) }
    if o == "wh" { return v == "e" || v == "i" }
    if o == "y" { return !["i", "i_e", "ir", "ee"].contains(v) }
    return true
}

struct Pattern { let id, title, note: String; let made: [(String, String, String)]; let real: [String] }
func combine(_ onsets: [String], _ vowels: [String], _ codas: [String], except: Set<String> = []) -> [(String, String, String)] {
    onsets.flatMap { o in vowels.flatMap { v in codas.filter { !except.contains(v + $0) }.map { (o, v, $0) } } }.filter { readable($0.0, $0.1) }
}
let source = try! String(contentsOfFile: root + "/../Tilewell/Tilewell/Words.swift", encoding: .utf8)
/// The words of a list of the app, as plain spellings.
func list(_ id: String) -> [String] {
    let from = source.range(of: "WordList(id: \"\(id)\"")!.upperBound
    let open = source.range(of: "w(\"", range: from..<source.endIndex)!.upperBound
    let close = source.range(of: "\")", range: open..<source.endIndex)!.lowerBound
    return source[open..<close].split(separator: " ").map { $0.replacingOccurrences(of: "#[0-9]", with: "", options: .regularExpression).replacingOccurrences(of: ".", with: "") }
}
let short = ["a", "e", "i", "o", "u"]
let all = singles + blends
let patterns: [Pattern] = short.map { v in
    Pattern(id: "short-" + v, title: "Short \(v) (CVC)", note: "Consonant, short \(v), consonant.", made: combine(singles, [v], ends), real: list("short-" + v))
} + [
    Pattern(id: "digraphs", title: "Digraphs: sh, ch, th, wh, ck", note: "Two letters, one sound, with a short vowel.",
            made: combine(["sh", "ch", "th", "wh"], short, ["b", "d", "g", "m", "n", "p", "t", "ck"]) + combine(singles, short, ["sh", "th", "ck"], except: ["oth"]),
            real: list("digraphs") + list("ck-ng-nk").filter { $0.hasSuffix("ck") }),
    Pattern(id: "ng-nk", title: "ng and nk", note: "Glued endings: ang, ing, ong, ung, ank, ink, onk, unk.",
            made: combine(all, ["a", "i", "o", "u"], ["ng", "nk"]), real: list("ck-ng-nk").filter { !$0.hasSuffix("ck") }),
    Pattern(id: "blends-start", title: "Beginning blends (CCVC)", note: "Two consonants you can both hear, a short vowel and a consonant.",
            made: combine(blends, short, ["b", "d", "g", "m", "n", "p", "t"]), real: list("blends-start")),
    Pattern(id: "blends-end", title: "Ending blends (CVCC)", note: "A short vowel and two consonants you can both hear.",
            made: combine(singles, short, ["mp", "nd", "nt", "st", "lt", "lk", "sk", "ft", "lp"], except: ["ost", "olt", "olk", "olp", "ind", "alt", "alk", "alp"]), real: list("blends-end")),
    Pattern(id: "silent-e", title: "Silent e (CVCe)", note: "The e is silent and the vowel says its name.",
            made: combine(all, ["a_e", "i_e", "o_e", "u_e"], ["b", "d", "k", "l", "m", "n", "p", "t"]), real: list("silent-e")),
    Pattern(id: "vowel-teams", title: "Vowel teams: ai, ay, ee, oa", note: "Only the teams that nearly always make one sound; ea, ow and oo can be read two ways, so they are left out.",
            made: combine(all, ["ai"], ["n", "l", "d", "t", "m"]) + combine(all, ["ay"], [""]) + combine(all, ["ee"], ["d", "p", "t", "k", "n", "m", "l"]) + combine(all, ["oa"], ["d", "t", "k", "p", "f", "m", "n"]),
            real: (list("ai-ay") + list("ee-ea") + list("oa-ow-oe")).filter { $0.range(of: "ai|ay|ee|oa", options: .regularExpression) != nil }),
    Pattern(id: "r-controlled", title: "R-controlled: ar, or, er, ir, ur", note: "The r changes the vowel. er, ir and ur sound the same.",
            made: combine(all, ["ar", "or", "er", "ir", "ur"], ["b", "d", "k", "m", "n", "p", "t"]), real: list("ar") + list("or") + list("er-ir-ur")),
]

// MARK: build

/// The same order every time, but not alphabetical.
func scramble(_ s: String) -> UInt64 { s.utf8.reduce(14695981039346656037) { ($0 ^ UInt64($1)) &* 1099511628211 } }

// The filter itself: words, names, sound-alikes and rude ones out; made-up ones in.
for (o, v, c) in [("c", "a", "t"), ("b", "o", "b"), ("b", "o_e", "t"), ("tr", "a_e", "n"), ("t", "ee", "m"), ("d", "e", "d"), ("w", "u", "n"), ("f", "u", "ck"), ("s", "u", "x"), ("d", "i", "x"), ("b", "er", "d")] {
    precondition(soundsReal(o, v, c), "\(o)\(v)\(c) got through")
}
precondition(!soundsReal("v", "o", "p"), "vop is a good one and was thrown out")

var data: [String] = [], html = "", total = 0
for p in patterns {
    let made = Set(p.made.filter { !soundsReal($0.0, $0.1, $0.2) }.map { spell($0.0, $0.1.contains("_") ? $0.1 : $0.1 + "_", $0.2) }).sorted { scramble($0) < scramble($1) }
    let real = p.real.filter { !rude.contains($0) }
    precondition(made.count >= 20 && real.count >= 8, "\(p.id): \(made.count) made up, \(real.count) real")
    precondition(made.allSatisfy { !isReal($0) && !rude.contains($0) } && real.allSatisfy { isReal($0) })
    total += made.count
    print(p.id, made.count, "made up,", real.count, "real:", made.prefix(14).joined(separator: " "))
    data.append("{id:\"\(p.id)\",title:\"\(p.title)\",made:\"\(made.joined(separator: " "))\",real:\"\(real.joined(separator: " "))\"}")
    html += "<h3 id=\"\(p.id)\">\(p.title)</h3>\n<p>\(p.note)</p>\n<p class=\"words\">\(made.prefix(30).joined(separator: ", "))</p>\n"
}
print(total, "made-up words")

var text = try! String(contentsOfFile: page, encoding: .utf8)
func put(_ s: String, between a: String, and b: String) {
    let i = text.range(of: a)!.upperBound, j = text.range(of: b)!.lowerBound
    text.replaceSubrange(i..<j, with: "\n" + s + "\n")
}
put("const PATTERNS=[\n" + data.joined(separator: ",\n") + "\n];", between: "/*data*/", and: "/*end data*/")
put(html, between: "<!--lists-->", and: "<!--end lists-->")
try! text.write(toFile: page, atomically: true, encoding: .utf8)
