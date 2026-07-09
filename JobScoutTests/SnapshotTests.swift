import XCTest
import SwiftUI
import ComposableArchitecture
@testable import JobScout

// Dependency-free "snapshot" tests: render each screen to an image via SwiftUI's
// built-in ImageRenderer and assert it produces a valid, non-empty bitmap without
// crashing. Catches view-wiring / layout regressions; CI-stable (no pixel-diff).
@MainActor
final class SnapshotTests: XCTestCase {

    private func renderedSize<V: View>(_ view: V, _ size: CGSize) throws -> CGSize {
        let renderer = ImageRenderer(content: view.frame(width: size.width, height: size.height))
        renderer.scale = 2
        let image = try XCTUnwrap(renderer.nsImage, "view failed to render")
        return image.size
    }

    func test_jobsList_renders() throws {
        @Shared(.jobs) var jobs: [Job] = []
        $jobs.withLock { $0 = Job.previewSamples }
        var state = JobsListFeature.State()
        state.filter = .all
        let view = JobsListView(store: Store(initialState: state) { JobsListFeature() })
        let size = try renderedSize(view, CGSize(width: 640, height: 420))
        XCTAssertGreaterThan(size.width, 0)
        XCTAssertGreaterThan(size.height, 0)
    }

    func test_menuBar_renders() throws {
        @Shared(.jobs) var jobs: [Job] = []
        $jobs.withLock { $0 = Job.previewSamples }
        let view = MenuBarView(store: Store(initialState: AppFeature.State()) { AppFeature() })
        let size = try renderedSize(view, CGSize(width: 340, height: 400))
        XCTAssertGreaterThan(size.width, 0)
    }

    func test_profile_renders() throws {
        let view = ProfileView(store: Store(initialState: ProfileFeature.State()) { ProfileFeature() })
        let size = try renderedSize(view, CGSize(width: 460, height: 600))
        XCTAssertGreaterThan(size.width, 0)
    }

    func test_watchlist_renders() throws {
        let view = WatchlistView(store: Store(initialState: WatchlistFeature.State()) { WatchlistFeature() })
        let size = try renderedSize(view, CGSize(width: 600, height: 500))
        XCTAssertGreaterThan(size.width, 0)
    }
}
