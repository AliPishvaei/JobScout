import Foundation

enum ATS: String, Codable, CaseIterable, Equatable { case greenhouse, lever, ashby }
enum Status: String, Codable, Equatable { case new, applied, skipped }
enum AIProvider: String, Codable, CaseIterable, Equatable { case none, openai, claude, gemini }

struct Company: Codable, Equatable, Identifiable {
    var name: String; var ats: ATS; var slug: String
    var id: String { "\(ats.rawValue):\(slug)" }
}

struct StoredCV: Codable, Equatable { var filename: String; var importedAt: Date }

struct Profile: Codable, Equatable {
    var haveSkills: [String: [String]]
    var missingSkills: [String: [String]]
    var matchThreshold: Int
    var closeThreshold: Int
}

struct Config: Codable, Equatable {
    var watchlist: [Company]; var profile: Profile; var cv: StoredCV?
    var aiProvider: AIProvider?
}

struct RawJob: Equatable {
    var jobid, title, url, location, text, company: String; var ats: ATS
    var postedAt: Date? = nil
}

struct Match: Equatable { var score: Int; var matched: [String]; var missing: [String] }

struct Job: Codable, Equatable, Identifiable {
    var id: String
    var company, title, url, location: String
    var locFlags: [String]
    var score: Int
    var matched, missing: [String]
    var firstSeen, lastSeen: Date
    var postedAt: Date? = nil
    var status: Status
    var appliedDate: Date?
    var notes: String
}
