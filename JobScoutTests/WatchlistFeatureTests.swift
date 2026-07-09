import XCTest
import ComposableArchitecture
@testable import JobScout
@MainActor
final class WatchlistFeatureTests: XCTestCase {
    func test_add_and_remove_company() async {
        let store = TestStore(initialState: WatchlistFeature.State()) { WatchlistFeature() }
        store.state.$config.withLock { $0.watchlist = [] }
        let c = Company(name: "Ramp", ats: .ashby, slug: "ramp")
        await store.send(.addCompany(c)) { $0.$config.withLock { $0.watchlist = [c] } }
        await store.send(.removeCompany("ashby:ramp")) { $0.$config.withLock { $0.watchlist = [] } }
    }
    func test_verify_ok() async {
        let store = TestStore(initialState: WatchlistFeature.State()) { WatchlistFeature() }
            withDependencies: { $0.pollClient.verify = { _ in .ok(42) } }
        let c = Company(name: "Ramp", ats: .ashby, slug: "ramp")
        store.state.$config.withLock { $0.watchlist = [c] }
        await store.send(.verify("ashby:ramp"))
        await store.receive(\.verifyResponse) { $0.verifyResults["ashby:ramp"] = .ok(42) }
    }
}
