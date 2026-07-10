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

    func test_applicantProfileJSON_contains_all_keys() throws {
        var p = ApplicantProfile(); p.firstName = "Ali"; p.email = "a@b.com"
        let json = applicantProfileJSON(p)
        let data = json.data(using: .utf8)!
        let obj = try JSONDecoder().decode(ApplicantProfile.self, from: data)
        XCTAssertEqual(obj.firstName, "Ali")
        XCTAssertEqual(obj.email, "a@b.com")
        XCTAssertTrue(json.contains("\"preferredName\""))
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

    func test_exportForExtension_copies_json_and_sets_status() async {
        let copied = LockIsolated<String?>(nil)
        let store = TestStore(initialState: ProfileFeature.State()) { ProfileFeature() } withDependencies: {
            $0.pasteboard = PasteboardClient(copy: { text in copied.setValue(text) })
        }
        store.state.$config.withLock {
            var p = ApplicantProfile(); p.firstName = "Ali"; $0.applicant = p
        }
        await store.send(.exportForExtension) {
            $0.aiStatus = "Profile JSON copied — paste it into the browser extension's Options."
        }
        XCTAssertNotNil(copied.value)
        XCTAssertTrue(copied.value!.contains("\"firstName\""))
        XCTAssertTrue(copied.value!.contains("Ali"))
    }
}
