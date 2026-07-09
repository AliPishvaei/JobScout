import Foundation
import PDFKit
import ComposableArchitecture

enum SkillSource: Equatable { case catalog, ai }

struct SkillSuggestion: Equatable, Identifiable {
    let name: String
    let aliases: [String]
    var source: SkillSource = .catalog
    var id: String { name }
}

struct CVScan: Equatable {
    var adds: [SkillSuggestion]   // found in CV text, not already in profile.haveSkills
    var unrelated: [String]       // profile.haveSkills keys NOT found in CV text
}

enum CVCatalog {
    // Superset vocabulary used to detect skills in a CV. skill -> alias patterns.
    static let skills: [String: [String]] = [
        "swift": ["swift"], "swiftui": ["swiftui", "swift ui"], "uikit": ["uikit"],
        "objective-c": ["objective-c", "objective c", "objc"], "cocoa touch": ["cocoa touch", "cocoa"],
        "mvvm": ["mvvm"], "mvvm-c": ["mvvm-c", "coordinator", "coordinators"],
        "viper": ["viper"], "clean swift": ["clean swift"], "tca": ["composable architecture", "tca"],
        "combine": ["combine"], "rxswift": ["rxswift", "reactivex"], "async/await": ["async/await", "async await", "structured concurrency"],
        "kotlin": ["kotlin"], "kmp": ["kmp", "kotlin multiplatform", "multiplatform"],
        "coredata": ["coredata", "core data"], "swiftdata": ["swiftdata", "swift data"],
        "core animation": ["core animation"], "metal": ["metal"], "arkit": ["arkit"],
        "mapkit": ["mapkit"], "storekit": ["storekit", "in-app purchase", "in app purchase"],
        "avfoundation": ["avfoundation", "av foundation"], "widgetkit": ["widgetkit", "widget", "widgets", "app extension", "extensions"],
        "push notifications": ["push notification", "apns", "unusernotification"],
        "deep linking": ["deep link", "deeplink", "universal link", "url routing", "url scheme"],
        "accessibility": ["accessibility", "a11y", "voiceover", "wcag"],
        "unit testing": ["unit test", "xctest", "unit-test", "tdd"],
        "snapshot testing": ["snapshot test", "snapshot testing"],
        "ui testing": ["ui test", "xcuitest"],
        "ci/cd": ["ci/cd", "cicd", "continuous integration", "continuous delivery"],
        "fastlane": ["fastlane"], "bitrise": ["bitrise"], "github actions": ["github actions"], "jenkins": ["jenkins"],
        "spm": ["swift package manager", "spm", "swift packages"], "cocoapods": ["cocoapods"], "carthage": ["carthage"],
        "modularization": ["modular", "modularization", "monorepo", "modularize"],
        "git": ["git", "github", "gitlab"], "rest": ["rest", "restful", "rest api"], "graphql": ["graphql"],
        "networking": ["networking", "urlsession", "alamofire"],
        "security": ["ssl pinning", "certificate pinning", "biometric", "faceid", "touchid", "keychain", "encryption", "token encryption", "penetration test", "pen test", "app security", "mobile security"],
        "ai": ["ai-powered", "ai powered", "ai features", "artificial intelligence", "genai", "ai-driven", "on-device ml"],
        "ml": ["machine learning", "core ml", "coreml", "createml", "llm"],
        "experimentation": ["a/b test", "a/b testing", "ab testing", "experimentation", "amplitude", "feature flag", "feature flags"],
        "analytics": ["analytics", "instrumentation", "tracking", "event tracking", "firebase"],
        "performance": ["performance", "instruments", "profiling", "optimization", "memory profiling"],
        "agile": ["agile", "scrum", "kanban"],
        "marketplace": ["marketplace", "classifieds", "listings"],
        "fintech": ["fintech", "payments", "banking", "financial", "wallet", "p2p"],
        "ecommerce": ["e-commerce", "ecommerce", "commerce"]
    ]
}

func extractCVText(_ url: URL) -> String {
    if url.pathExtension.lowercased() == "pdf", let doc = PDFDocument(url: url) {
        return doc.string ?? ""
    }
    return (try? String(contentsOf: url, encoding: .utf8)) ?? ""
}

private func aliasFound(_ aliases: [String], in text: String) -> Bool {
    aliases.contains { a in
        let pattern = a.rangeOfCharacter(from: CharacterSet(charactersIn: ".\\+[]")) == nil ? "\\b\(NSRegularExpression.escapedPattern(for: a))\\b" : a
        guard let re = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else { return false }
        return re.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) != nil
    }
}

func analyzeCV(url: URL, profile: Profile) -> CVScan {
    let text = extractCVText(url).lowercased()
    let foundCatalog = CVCatalog.skills.filter { aliasFound($0.value, in: text) }
    let adds = foundCatalog
        .filter { profile.haveSkills[$0.key] == nil }
        .map { SkillSuggestion(name: $0.key, aliases: $0.value) }
        .sorted { $0.name < $1.name }
    let unrelated = profile.haveSkills
        .filter { !aliasFound($0.value, in: text) }
        .map(\.key)
        .sorted()
    return CVScan(adds: adds, unrelated: unrelated)
}

struct CVAnalyzer {
    var analyze: @Sendable (URL, Profile) -> CVScan
}
extension CVAnalyzer: DependencyKey {
    static let liveValue = CVAnalyzer(analyze: { analyzeCV(url: $0, profile: $1) })
    static let testValue = CVAnalyzer(analyze: { _, _ in CVScan(adds: [], unrelated: []) })
}
extension DependencyValues {
    var cvAnalyzer: CVAnalyzer { get { self[CVAnalyzer.self] } set { self[CVAnalyzer.self] = newValue } }
}
