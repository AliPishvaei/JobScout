import XCTest
import ComposableArchitecture
@testable import JobScout

@MainActor
final class AppFeatureTests: XCTestCase {
    func test_merge_preserves_status_and_flags_new_matches() {
        let existing = [Job(id: "greenhouse:x:1", company: "X", title: "iOS", url: "u", location: "US",
            locFlags: ["us"], score: 90, matched: ["swift"], missing: [], firstSeen: .distantPast,
            lastSeen: .distantPast, status: .applied, appliedDate: nil, notes: "")]
        let incoming = [
            Job(id: "greenhouse:x:1", company: "X", title: "iOS", url: "u", location: "US", locFlags: ["us"],
                score: 90, matched: ["swift"], missing: [], firstSeen: .distantPast, lastSeen: .distantPast,
                status: .new, appliedDate: nil, notes: ""),
            Job(id: "greenhouse:x:2", company: "X", title: "Senior iOS", url: "u2", location: "US", locFlags: ["us"],
                score: 100, matched: ["swift"], missing: [], firstSeen: .distantPast, lastSeen: .distantPast,
                status: .new, appliedDate: nil, notes: "")]
        let (merged, newMatches) = mergeJobs(existing: existing, incoming: incoming, now: Date())
        XCTAssertEqual(merged.first { $0.id == "greenhouse:x:1" }?.status, .applied) // preserved
        XCTAssertEqual(newMatches.map(\.id), ["greenhouse:x:2"])                      // only genuinely new
    }
}
