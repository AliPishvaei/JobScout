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

    func test_setApplicantField_updates_config() async {
        let store = TestStore(initialState: ProfileFeature.State()) { ProfileFeature() }
        store.state.$config.withLock { $0.applicant = ApplicantProfile() }
        await store.send(.setApplicantField(.email, "a@b.com")) {
            $0.$config.withLock { $0.applicant?.email = "a@b.com" }
        }
    }

    func test_contactResponse_merges_nonEmpty_only() async {
        let store = TestStore(initialState: ProfileFeature.State()) { ProfileFeature() }
        store.state.$config.withLock {
            var p = ApplicantProfile(); p.firstName = "Existing"; $0.applicant = p
        }
        var incoming = ApplicantProfile(); incoming.email = "new@b.com"
        await store.send(.contactResponse(incoming)) {
            $0.$config.withLock {
                $0.applicant?.email = "new@b.com"
            }
            $0.aiStatus = "Contact info updated."
        }
    }
}
