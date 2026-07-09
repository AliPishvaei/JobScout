import XCTest
@testable import JobScout

final class DefaultConfigTests: XCTestCase {
    func test_default_config_loads_with_watchlist_and_skills() {
        let c = loadDefaultConfig()
        XCTAssertGreaterThanOrEqual(c.watchlist.count, 20)
        XCTAssertFalse(c.profile.haveSkills.isEmpty)
        XCTAssertEqual(c.profile.matchThreshold, 85)
    }
}
