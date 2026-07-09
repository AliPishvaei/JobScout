import Foundation

private func firstMatch(_ pattern: String, in text: String) -> String {
    guard let re = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else { return "" }
    let range = NSRange(text.startIndex..., in: text)
    guard let m = re.firstMatch(in: text, range: range), let r = Range(m.range, in: text) else { return "" }
    return String(text[r]).trimmingCharacters(in: .whitespaces)
}

func extractContactRegex(from text: String) -> ApplicantProfile {
    var p = ApplicantProfile()
    p.email = firstMatch(#"[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}"#, in: text)
    p.phone = firstMatch(#"\+?\d[\d \-\(\)]{7,}\d"#, in: text)
    p.linkedIn = firstMatch(#"https?://(www\.)?linkedin\.com/in/[A-Z0-9\-_%]+"#, in: text)
    p.website = firstMatch(#"https?://(?!(www\.)?linkedin\.com)[A-Z0-9.\-]+\.[A-Z]{2,}(/[^\s]*)?"#, in: text)
    return p
}
