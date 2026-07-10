import Foundation
import ComposableArchitecture

enum AIError: Error { case notConfigured, badResponse }

private let prompt = """
You are given the text of a résumé/CV. Extract the candidate's technical and professional \
skills — programming languages, frameworks, libraries, tools, platforms, and methodologies. \
Return ONLY a JSON array of short lowercase strings (e.g. ["swift","swiftui","ci/cd"]). \
No prose, no markdown, no keys — just the array.
"""

private func parseSkills(from text: String) -> [String] {
    guard let start = text.firstIndex(of: "["), let end = text.lastIndex(of: "]") else { return [] }
    let slice = String(text[start...end])
    guard let data = slice.data(using: .utf8),
          let arr = try? JSONDecoder().decode([String].self, from: data) else { return [] }
    return arr.map { $0.trimmingCharacters(in: .whitespaces).lowercased() }.filter { !$0.isEmpty }
}

private func postJSON(_ url: URL, headers: [String: String], body: [String: Any]) async throws -> Data {
    var req = URLRequest(url: url)
    req.httpMethod = "POST"
    req.setValue("application/json", forHTTPHeaderField: "Content-Type")
    for (k, v) in headers { req.setValue(v, forHTTPHeaderField: k) }
    req.httpBody = try JSONSerialization.data(withJSONObject: body)
    req.timeoutInterval = 60
    let (data, resp) = try await URLSession.shared.data(for: req)
    if let http = resp as? HTTPURLResponse, http.statusCode >= 400 { throw AIError.badResponse }
    return data
}

private let contactPrompt = """
You are given the text of a résumé/CV. Extract the candidate's contact details. \
Return ONLY a JSON object with exactly these string keys (empty string if unknown): \
firstName, lastName, preferredName, email, phone, linkedIn, website. \
No prose, no markdown.
"""

private func parseContact(from text: String) -> ApplicantProfile {
    guard let start = text.firstIndex(of: "{"), let end = text.lastIndex(of: "}") else { return ApplicantProfile() }
    let slice = String(text[start...end])
    guard let data = slice.data(using: .utf8),
          let p = try? JSONDecoder().decode(ApplicantProfile.self, from: data) else { return ApplicantProfile() }
    return p
}

private func openAIContact(_ cv: String, _ key: String) async throws -> ApplicantProfile {
    let data = try await postJSON(
        URL(string: "https://api.openai.com/v1/chat/completions")!,
        headers: ["Authorization": "Bearer \(key)"],
        body: ["model": "gpt-4o-mini", "temperature": 0,
               "messages": [["role": "user", "content": contactPrompt + "\n\nCV:\n" + cv]]])
    guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
          let choices = json["choices"] as? [[String: Any]],
          let msg = choices.first?["message"] as? [String: Any],
          let content = msg["content"] as? String else { throw AIError.badResponse }
    return parseContact(from: content)
}

private func claudeContact(_ cv: String, _ key: String) async throws -> ApplicantProfile {
    let data = try await postJSON(
        URL(string: "https://api.anthropic.com/v1/messages")!,
        headers: ["x-api-key": key, "anthropic-version": "2023-06-01"],
        body: ["model": "claude-3-5-haiku-latest", "max_tokens": 1024,
               "messages": [["role": "user", "content": contactPrompt + "\n\nCV:\n" + cv]]])
    guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
          let content = json["content"] as? [[String: Any]],
          let text = content.first?["text"] as? String else { throw AIError.badResponse }
    return parseContact(from: text)
}

private func geminiContact(_ cv: String, _ key: String) async throws -> ApplicantProfile {
    let data = try await postJSON(
        URL(string: "https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-flash:generateContent?key=\(key)")!,
        headers: [:],
        body: ["contents": [["parts": [["text": contactPrompt + "\n\nCV:\n" + cv]]]]])
    guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
          let candidates = json["candidates"] as? [[String: Any]],
          let content = candidates.first?["content"] as? [String: Any],
          let parts = content["parts"] as? [[String: Any]],
          let text = parts.first?["text"] as? String else { throw AIError.badResponse }
    return parseContact(from: text)
}

private func openAI(_ cv: String, _ key: String) async throws -> [String] {
    let data = try await postJSON(
        URL(string: "https://api.openai.com/v1/chat/completions")!,
        headers: ["Authorization": "Bearer \(key)"],
        body: ["model": "gpt-4o-mini", "temperature": 0,
               "messages": [["role": "user", "content": prompt + "\n\nCV:\n" + cv]]])
    guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
          let choices = json["choices"] as? [[String: Any]],
          let msg = choices.first?["message"] as? [String: Any],
          let content = msg["content"] as? String else { throw AIError.badResponse }
    return parseSkills(from: content)
}

private func claude(_ cv: String, _ key: String) async throws -> [String] {
    let data = try await postJSON(
        URL(string: "https://api.anthropic.com/v1/messages")!,
        headers: ["x-api-key": key, "anthropic-version": "2023-06-01"],
        body: ["model": "claude-3-5-haiku-latest", "max_tokens": 1024,
               "messages": [["role": "user", "content": prompt + "\n\nCV:\n" + cv]]])
    guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
          let content = json["content"] as? [[String: Any]],
          let text = content.first?["text"] as? String else { throw AIError.badResponse }
    return parseSkills(from: text)
}

private func gemini(_ cv: String, _ key: String) async throws -> [String] {
    let data = try await postJSON(
        URL(string: "https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-flash:generateContent?key=\(key)")!,
        headers: [:],
        body: ["contents": [["parts": [["text": prompt + "\n\nCV:\n" + cv]]]]])
    guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
          let candidates = json["candidates"] as? [[String: Any]],
          let content = candidates.first?["content"] as? [String: Any],
          let parts = content["parts"] as? [[String: Any]],
          let text = parts.first?["text"] as? String else { throw AIError.badResponse }
    return parseSkills(from: text)
}

struct AIClient {
    var extractSkills: @Sendable (_ cvText: String, _ provider: AIProvider, _ apiKey: String) async throws -> [String]
    var extractContact: @Sendable (_ cvText: String, _ provider: AIProvider, _ apiKey: String) async throws -> ApplicantProfile
}
extension AIClient: DependencyKey {
    static let liveValue = AIClient(
        extractSkills: { cv, provider, key in
            switch provider {
            case .none: throw AIError.notConfigured
            case .openai: return try await openAI(cv, key)
            case .claude: return try await claude(cv, key)
            case .gemini: return try await gemini(cv, key)
            }
        },
        extractContact: { cv, provider, key in
            switch provider {
            case .none: throw AIError.notConfigured
            case .openai: return try await openAIContact(cv, key)
            case .claude: return try await claudeContact(cv, key)
            case .gemini: return try await geminiContact(cv, key)
            }
        })
    static let testValue = AIClient(
        extractSkills: { _, _, _ in [] },
        extractContact: { _, _, _ in ApplicantProfile() })
}
extension DependencyValues {
    var aiClient: AIClient { get { self[AIClient.self] } set { self[AIClient.self] = newValue } }
}
