import Foundation
import AppKit
import ComposableArchitecture

@Reducer
struct JobsListFeature {
    @ObservableState
    struct State: Equatable {
        @Shared(.jobs) var jobs: [Job] = []
        @Shared(.lastPolled) var lastPolled: Date?
        var filter: Filter = .new
        var sort: Sort = .score
        var visible: [Job] {
            let filtered = jobs.filter { job in
                switch filter {
                case .all: return true
                case .new: return job.status == .new
                case .applied: return job.status == .applied
                case .skipped: return job.status == .skipped
                }
            }
            switch sort {
            case .score: return filtered.sorted { $0.score > $1.score }
            case .skills: return filtered.sorted { $0.matched.count > $1.matched.count }
            case .date: return filtered.sorted { $0.firstSeen > $1.firstSeen }
            }
        }
    }
    enum Filter: Equatable { case new, applied, skipped, all }
    enum Sort: Equatable { case score, skills, date }
    enum Action { case setFilter(Filter), setSort(Sort), open(Job)
                  case markApplied(Job.ID), skip(Job.ID), reopen(Job.ID) }
    @Dependency(\.date.now) var now

    var body: some ReducerOf<Self> {
        Reduce { state, action in
            func mutate(_ id: Job.ID, _ f: (inout Job) -> Void) {
                state.$jobs.withLock { if let i = $0.firstIndex(where: { $0.id == id }) { f(&$0[i]) } }
            }
            switch action {
            case let .setFilter(x): state.filter = x; return .none
            case let .setSort(x): state.sort = x; return .none
            case let .open(job):
                guard let url = URL(string: job.url) else { return .none }
                return .run { _ in await MainActor.run { _ = NSWorkspace.shared.open(url) } }
            case let .markApplied(id): mutate(id) { $0.status = .applied; $0.appliedDate = now }; return .none
            case let .skip(id): mutate(id) { $0.status = .skipped }; return .none
            case let .reopen(id): mutate(id) { $0.status = .new; $0.appliedDate = nil }; return .none
            }
        }
    }
}
