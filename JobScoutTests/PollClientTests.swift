import XCTest
@testable import JobScout

final class PollClientTests: XCTestCase {
    private func fixture(_ name: String) throws -> Data {
        let url = Bundle(for: Self.self).url(forResource: name, withExtension: "json")!
        return try Data(contentsOf: url)
    }
    func test_parse_greenhouse() throws {
        let jobs = try parseGreenhouse(fixture("greenhouse"), company: "Instacart", slug: "instacart")
        XCTAssertFalse(jobs.isEmpty)
        XCTAssertEqual(jobs[0].ats, .greenhouse)
        XCTAssertFalse(jobs[0].title.isEmpty)
    }
    func test_parse_lever() throws {
        XCTAssertFalse(try parseLever(fixture("lever"), company: "WS", slug: "ws").isEmpty)
    }
    func test_parse_ashby() throws {
        XCTAssertFalse(try parseAshby(fixture("ashby"), company: "Ramp", slug: "ramp").isEmpty)
    }
    func test_strip_html() {
        XCTAssertEqual(stripHTML("<p>Hi &amp; bye</p>"), "Hi & bye")
    }
}
