import XCTest
import ComposableArchitecture
@testable import JobScout
@MainActor
final class ProfileFeatureTests: XCTestCase {
    func test_addSkill_updates_config_profile() async {
        let store = TestStore(initialState: ProfileFeature.State()) { ProfileFeature() }
        store.state.$config.withLock { $0.profile.haveSkills = [:] }
        await store.send(.addSkill(name: "swift", aliases: ["swift"], have: true)) {
            $0.$config.withLock { $0.profile.haveSkills["swift"] = ["swift"] }
        }
    }
}
