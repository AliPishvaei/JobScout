import Foundation

enum FormField: String, CaseIterable {
    case firstName, lastName, preferredName, email, phone, linkedIn, website
}

func applicantValue(_ field: FormField, from p: ApplicantProfile) -> String {
    switch field {
    case .firstName: return p.firstName
    case .lastName: return p.lastName
    case .preferredName: return p.preferredName
    case .email: return p.email
    case .phone: return p.phone
    case .linkedIn: return p.linkedIn
    case .website: return p.website
    }
}
