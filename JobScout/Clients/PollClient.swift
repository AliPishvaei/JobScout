import Foundation
import ComposableArchitecture

struct FeedError: Equatable { let company: String; let message: String }
enum VerifyResult: Equatable { case ok(Int); case dead(String) }

func stripHTML(_ s: String) -> String {
    let noTags = s.replacingOccurrences(of: "<[^>]+>", with: " ", options: .regularExpression)
    let collapsed = noTags.replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
    return (collapsed as NSString).replacingOccurrences(of: "&amp;", with: "&")
        .replacingOccurrences(of: "&nbsp;", with: " ").trimmingCharacters(in: .whitespaces)
}

private let isoFull: ISO8601DateFormatter = {
    let f = ISO8601DateFormatter(); f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]; return f
}()
private let isoPlain: ISO8601DateFormatter = {
    let f = ISO8601DateFormatter(); f.formatOptions = [.withInternetDateTime]; return f
}()
func parseISODate(_ s: String?) -> Date? {
    guard let s, !s.isEmpty else { return nil }
    return isoFull.date(from: s) ?? isoPlain.date(from: s)
}

private struct GreenhouseLocation: Decodable { let name: String? }
private struct GreenhouseJob: Decodable {
    let id: Int; let title: String; let absolute_url: String
    let location: GreenhouseLocation?; let content: String?; let updated_at: String?
}
private struct GreenhouseFeed: Decodable { let jobs: [GreenhouseJob] }

private struct LeverCategories: Decodable { let location: String? }
private struct LeverPosting: Decodable {
    let id: String; let text: String; let hostedUrl: String
    let categories: LeverCategories?; let descriptionPlain: String?; let createdAt: Double?
}

private struct AshbyJob: Decodable {
    let id: String?; let title: String; let jobUrl: String?; let location: String?
    let descriptionPlain: String?; let publishedAt: String?; let updatedAt: String?
}
private struct AshbyFeed: Decodable { let jobs: [AshbyJob] }

func parseGreenhouse(_ data: Data, company: String, slug: String) throws -> [RawJob] {
    let feed = try JSONDecoder().decode(GreenhouseFeed.self, from: data)
    return feed.jobs.map { RawJob(jobid: String($0.id), title: $0.title, url: $0.absolute_url,
        location: $0.location?.name ?? "", text: stripHTML($0.content ?? ""), company: company, ats: .greenhouse,
        postedAt: parseISODate($0.updated_at)) }
}

func parseLever(_ data: Data, company: String, slug: String) throws -> [RawJob] {
    let postings = try JSONDecoder().decode([LeverPosting].self, from: data)
    return postings.map { RawJob(jobid: $0.id, title: $0.text, url: $0.hostedUrl,
        location: $0.categories?.location ?? "", text: $0.descriptionPlain ?? "", company: company, ats: .lever,
        postedAt: $0.createdAt.map { Date(timeIntervalSince1970: $0 / 1000) }) }
}

func parseAshby(_ data: Data, company: String, slug: String) throws -> [RawJob] {
    let feed = try JSONDecoder().decode(AshbyFeed.self, from: data)
    return feed.jobs.map { RawJob(jobid: $0.id ?? $0.title, title: $0.title, url: $0.jobUrl ?? "",
        location: $0.location ?? "", text: $0.descriptionPlain ?? "", company: company, ats: .ashby,
        postedAt: parseISODate($0.publishedAt ?? $0.updatedAt)) }
}

private func feedURL(_ c: Company) -> URL {
    switch c.ats {
    case .greenhouse: return URL(string: "https://boards-api.greenhouse.io/v1/boards/\(c.slug)/jobs?content=true")!
    case .lever:      return URL(string: "https://api.lever.co/v0/postings/\(c.slug)?mode=json")!
    case .ashby:      return URL(string: "https://api.ashbyhq.com/posting-api/job-board/\(c.slug)")!
    }
}
private func parse(_ data: Data, _ c: Company) throws -> [RawJob] {
    switch c.ats {
    case .greenhouse: return try parseGreenhouse(data, company: c.name, slug: c.slug)
    case .lever:      return try parseLever(data, company: c.name, slug: c.slug)
    case .ashby:      return try parseAshby(data, company: c.name, slug: c.slug)
    }
}

struct PollClient {
    var fetchAll: @Sendable ([Company]) async -> ([RawJob], [FeedError])
    var verify: @Sendable (Company) async -> VerifyResult
}
extension PollClient: DependencyKey {
    static let liveValue = PollClient(
        fetchAll: { companies in
            await withTaskGroup(of: (Result<[RawJob], Error>, String).self) { group in
                for c in companies {
                    group.addTask {
                        do {
                            var req = URLRequest(url: feedURL(c)); req.timeoutInterval = 20
                            req.setValue("Mozilla/5.0 (JobScout)", forHTTPHeaderField: "User-Agent")
                            let (data, _) = try await URLSession.shared.data(for: req)
                            return (.success(try parse(data, c)), c.name)
                        } catch { return (.failure(error), c.name) }
                    }
                }
                var jobs: [RawJob] = []; var errs: [FeedError] = []
                for await (res, name) in group {
                    switch res {
                    case .success(let list): jobs += list
                    case .failure(let error): errs.append(FeedError(company: name, message: "\(error)"))
                    }
                }
                return (jobs, errs)
            }
        },
        verify: { c in
            do {
                var req = URLRequest(url: feedURL(c)); req.timeoutInterval = 15
                req.setValue("Mozilla/5.0 (JobScout)", forHTTPHeaderField: "User-Agent")
                let (data, resp) = try await URLSession.shared.data(for: req)
                if let http = resp as? HTTPURLResponse, http.statusCode >= 400 { return .dead("HTTP \(http.statusCode)") }
                return .ok((try? parse(data, c).count) ?? 0)
            } catch { return .dead("\(error)") }
        })
    static let testValue = PollClient(
        fetchAll: { _ in ([], []) },
        verify: { _ in .dead("test") })
}
extension DependencyValues {
    var pollClient: PollClient { get { self[PollClient.self] } set { self[PollClient.self] = newValue } }
}
