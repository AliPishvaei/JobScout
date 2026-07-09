#if DEBUG
import Foundation

extension Job {
    static let previewSamples: [Job] = [
        Job(id: "ashby:ramp:1", company: "Ramp", title: "Staff Software Engineer | iOS",
            url: "https://jobs.ashbyhq.com/ramp/1", location: "New York, NY", locFlags: ["us"],
            score: 100, matched: ["swift", "swiftui", "tca", "fintech", "widgetkit"], missing: [],
            firstSeen: .now, lastSeen: .now, status: .new, appliedDate: nil, notes: ""),
        Job(id: "greenhouse:instacart:2", company: "Instacart", title: "Senior iOS Engineer",
            url: "https://instacart.careers/2", location: "Canada - Remote", locFlags: ["remote", "canada"],
            score: 87, matched: ["swift", "swiftui", "uikit", "mvvm", "spm"], missing: ["graphql", "rxswift"],
            firstSeen: .now, lastSeen: .now, status: .applied, appliedDate: .now, notes: "applied"),
        Job(id: "greenhouse:reddit:3", company: "Reddit", title: "Staff iOS Engineer, Media",
            url: "https://example.com/3", location: "Remote - United States", locFlags: ["remote", "us"],
            score: 80, matched: ["swift", "performance"], missing: ["rxswift"],
            firstSeen: .now, lastSeen: .now, status: .skipped, appliedDate: nil, notes: "")
    ]
}
#endif
