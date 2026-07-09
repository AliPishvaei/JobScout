import XCTest
@testable import JobScout

final class ModelsTests: XCTestCase {
    func test_company_id_is_ats_and_slug() {
        let c = Company(name: "Instacart", ats: .greenhouse, slug: "instacart")
        XCTAssertEqual(c.id, "greenhouse:instacart")
    }
    func test_job_roundtrips_codable() throws {
        let j = Job(id: "greenhouse:instacart:1", company: "Instacart", title: "Senior iOS",
                    url: "https://x", location: "Remote", locFlags: ["remote"], score: 87,
                    matched: ["swift"], missing: [], firstSeen: Date(timeIntervalSince1970: 0),
                    lastSeen: Date(timeIntervalSince1970: 0), status: .new, appliedDate: nil, notes: "")
        let data = try JSONEncoder().encode(j)
        XCTAssertEqual(try JSONDecoder().decode(Job.self, from: data), j)
    }
}
