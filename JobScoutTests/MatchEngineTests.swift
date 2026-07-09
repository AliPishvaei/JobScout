import XCTest
@testable import JobScout

final class MatchEngineTests: XCTestCase {
    let profile = Profile(
        haveSkills: ["swift": ["swift"], "swiftui": ["swiftui"], "uikit": ["uikit"],
                     "performance": ["performance"], "fintech": ["fintech"]],
        missingSkills: ["graphql": ["graphql"], "rxswift": ["rxswift"]],
        matchThreshold: 85, closeThreshold: 72)

    private func raw(_ title: String, _ text: String) -> RawJob {
        RawJob(jobid: "1", title: title, url: "u", location: "Remote - US", text: text,
               company: "X", ats: .greenhouse)
    }

    func test_real_ios_role_scores_by_skill_coverage() {
        let m = matchScore(raw("Senior iOS Engineer", "swift swiftui uikit performance"), profile)
        XCTAssertEqual(m?.score, 100)
    }
    func test_missing_skill_lowers_score() {
        let m = matchScore(raw("iOS Engineer", "swift graphql"), profile)
        XCTAssertEqual(m?.score, 50) // 1 have of 2 mentioned
    }
    func test_non_engineering_title_rejected() {
        XCTAssertNil(matchScore(raw("Knowledge Strategist", "various swift teams"), profile))
    }
    func test_banking_ops_swift_wire_rejected() {
        XCTAssertNil(matchScore(raw("Manager, Banking Operations", "SWIFT wire performance fintech"), profile))
    }
    func test_android_only_rejected() {
        XCTAssertNil(matchScore(raw("Mobile Engineer, Android", "kotlin android"), profile))
    }
    func test_generic_engineer_with_ios_body_accepted() {
        let m = matchScore(raw("Software Engineer", "we use swiftui and uikit daily"), profile)
        XCTAssertNotNil(m)
    }
    func test_location_flags() {
        XCTAssertEqual(locationFlags("Canada - Remote (ON)"), ["remote", "canada"])
    }
}
