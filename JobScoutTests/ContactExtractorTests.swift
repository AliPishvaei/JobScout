import XCTest
@testable import JobScout

final class ContactExtractorTests: XCTestCase {
    func test_regex_extracts_email_phone_linkedin() {
        let text = """
        Ali Pishvaei
        Email: ali@example.com  Phone: +49 170 1234567
        https://www.linkedin.com/in/alipishvaei
        https://alipishvaei.dev
        """
        let p = extractContactRegex(from: text)
        XCTAssertEqual(p.email, "ali@example.com")
        XCTAssertTrue(p.phone.contains("1234567"))
        XCTAssertTrue(p.linkedIn.contains("linkedin.com/in/alipishvaei"))
        XCTAssertTrue(p.website.contains("alipishvaei.dev"))
    }

    func test_regex_leaves_names_blank() {
        let p = extractContactRegex(from: "no contact info here")
        XCTAssertEqual(p.firstName, "")
        XCTAssertEqual(p.email, "")
    }
}
