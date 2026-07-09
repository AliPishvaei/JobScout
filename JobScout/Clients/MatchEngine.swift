import Foundation
import ComposableArchitecture

private func rx(_ p: String) -> NSRegularExpression? { try? NSRegularExpression(pattern: p, options: [.caseInsensitive]) }
private func hits(_ re: NSRegularExpression?, _ s: String) -> Bool {
    guard let re else { return false }
    return re.firstMatch(in: s, range: NSRange(s.startIndex..., in: s)) != nil
}

private let titleIOS  = rx(#"\b(ios|iphone|ipados|swiftui)\b"#)
private let titleEng  = rx(#"\b(engineer|developer|programmer|swe|architect)\b"#)
private let titleMob  = rx(#"\bmobile\b"#)
private let titleNeg  = rx(#"\b(manager|director|sales|account|operations|ops|representative|specialist|strategist|marketing|recruit\w*|designer|analyst|counsel|finance|partner|success|support|writer|business development|data scientist|product manager|program manager|solutions)\b"#)
private let bodyIOSTech = rx(#"\b(swiftui|uikit|xcode|cocoa touch|objective-c|swiftdata)\b"#)

func isIOSRole(title: String, body: String) -> Bool {
    let t = title.lowercased(), b = body.lowercased()
    if hits(titleNeg, t) { return false }
    if t.contains("android") && !hits(titleIOS, t) { return false }
    if hits(titleIOS, t) { return true }
    if hits(titleMob, t) && hits(titleEng, t) { return true }
    if hits(titleEng, t) && hits(bodyIOSTech, b) { return true }
    return false
}

private func aliasHit(_ aliases: [String], _ text: String) -> Bool {
    aliases.contains { a in
        let pattern = a.rangeOfCharacter(from: CharacterSet(charactersIn: ".\\+[]")) == nil ? "\\b\(a)\\b" : a
        return hits(rx(pattern), text)
    }
}

func matchScore(_ job: RawJob, _ profile: Profile) -> Match? {
    let text = (job.title + " " + job.text).lowercased()
    guard isIOSRole(title: job.title, body: job.text) else { return nil }
    let have = profile.haveSkills.filter { aliasHit($0.value, text) }.map(\.key)
    let miss = profile.missingSkills.filter { aliasHit($0.value, text) }.map(\.key)
    let required = Set(have).union(miss)
    guard !required.isEmpty else { return nil }
    let score = Int((100.0 * Double(have.count) / Double(required.count)).rounded())
    return Match(score: score, matched: have.sorted(), missing: miss.sorted())
}

func locationFlags(_ location: String) -> [String] {
    let l = location.lowercased(); var tags: [String] = []
    if l.contains("remote") { tags.append("remote") }
    if ["canada", "toronto", "vancouver", "ontario", "alberta"].contains(where: l.contains) { tags.append("canada") }
    if ["united states", "usa", " us ", ", ca", ", ny", ", tx", ", wa"].contains(where: l.contains) { tags.append("us") }
    return tags
}

struct MatchEngine {
    var score: @Sendable (RawJob, Profile) -> Match?
}
extension MatchEngine: DependencyKey {
    static let liveValue = MatchEngine(score: { matchScore($0, $1) })
    static let testValue = MatchEngine(score: { matchScore($0, $1) })
}
extension DependencyValues {
    var matchEngine: MatchEngine { get { self[MatchEngine.self] } set { self[MatchEngine.self] = newValue } }
}
