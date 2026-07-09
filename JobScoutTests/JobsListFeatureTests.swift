import XCTest
import ComposableArchitecture
@testable import JobScout

@MainActor
final class JobsListFeatureTests: XCTestCase {
    func test_markApplied_sets_status_and_date() async {
        let job = Job(id: "a", company: "X", title: "iOS", url: "u", location: "US", locFlags: [], score: 90,
            matched: [], missing: [], firstSeen: .distantPast, lastSeen: .distantPast, status: .new,
            appliedDate: nil, notes: "")
        let store = TestStore(initialState: JobsListFeature.State()) { JobsListFeature() }
            withDependencies: { $0.date.now = Date(timeIntervalSince1970: 100) }
        store.state.$jobs.withLock { $0 = [job] }
        await store.send(.markApplied("a")) {
            $0.$jobs.withLock { $0[0].status = .applied; $0[0].appliedDate = Date(timeIntervalSince1970: 100) }
        }
    }
}
