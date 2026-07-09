import XCTest
@testable import JobScout
final class NotificationClientTests: XCTestCase {
    func test_content_builder() {
        let j = Job(id: "a", company: "Ramp", title: "iOS Eng", url: "https://x", location: "US",
            locFlags: ["us"], score: 100, matched: ["swift"], missing: [], firstSeen: Date(), lastSeen: Date(),
            status: .new, appliedDate: nil, notes: "")
        let c = notificationContent(for: j)
        XCTAssertEqual(c.title, "100% — Ramp")
        XCTAssertTrue(c.body.contains("iOS Eng")); XCTAssertEqual(c.url, "https://x")
    }
}
