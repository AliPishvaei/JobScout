import XCTest
@testable import JobScout

final class FormFieldTests: XCTestCase {
    func test_value_maps_each_field() {
        var p = ApplicantProfile()
        p.firstName = "Ali"; p.email = "a@b.com"; p.linkedIn = "https://in/ali"
        XCTAssertEqual(applicantValue(.firstName, from: p), "Ali")
        XCTAssertEqual(applicantValue(.email, from: p), "a@b.com")
        XCTAssertEqual(applicantValue(.linkedIn, from: p), "https://in/ali")
    }
}
