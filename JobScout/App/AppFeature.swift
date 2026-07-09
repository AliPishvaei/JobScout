import Foundation
import ComposableArchitecture

func mergeJobs(existing: [Job], incoming: [Job], now: Date, matchThreshold: Int = 85) -> (merged: [Job], newMatches: [Job]) {
    var byID = Dictionary(uniqueKeysWithValues: existing.map { ($0.id, $0) })
    var newMatches: [Job] = []
    for var job in incoming {
        if var e = byID[job.id] {
            e.score = job.score; e.matched = job.matched; e.missing = job.missing; e.lastSeen = now
            if e.postedAt == nil { e.postedAt = job.postedAt }
            byID[job.id] = e
        }
        else { job.firstSeen = now; job.lastSeen = now; job.status = .new; byID[job.id] = job
               if job.score >= matchThreshold { newMatches.append(job) } }
    }
    return (Array(byID.values), newMatches)
}

@Reducer
struct AppFeature {
    @ObservableState
    struct State: Equatable {
        @Shared(.jobs) var jobs: [Job] = []
        @Shared(.appConfig) var config: Config = loadDefaultConfig()
        @Shared(.lastPolled) var lastPolled: Date? = nil
        var isPolling = false
        var lastFeedErrors: [FeedError] = []
        var launchAtLogin = false
    }
    enum Action { case task, pollTapped, pollStarted, pollResponse([RawJob], [FeedError])
                  case checkLaunchAtLogin, setLaunchAtLogin(Bool) }
    @Dependency(\.pollClient) var pollClient
    @Dependency(\.matchEngine) var matchEngine
    @Dependency(\.notificationClient) var notifications
    @Dependency(\.loginItemClient) var loginItem
    @Dependency(\.date.now) var now

    var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case .task:
                state.launchAtLogin = loginItem.isEnabled()
                return .run { [config = state.config] send in
                    while true {
                        await send(.pollStarted)
                        let (raw, errs) = await pollClient.fetchAll(config.watchlist)
                        await send(.pollResponse(raw, errs))
                        try await Task.sleep(for: .seconds(900))
                    }
                }
            case .pollStarted:
                state.isPolling = true
                return .none
            case .pollTapped:
                state.isPolling = true
                return .run { [config = state.config] send in
                    let (raw, errs) = await pollClient.fetchAll(config.watchlist)
                    await send(.pollResponse(raw, errs))
                }
            case let .pollResponse(raw, errs):
                state.isPolling = false; state.lastFeedErrors = errs
                state.$lastPolled.withLock { $0 = now }
                let profile = state.config.profile
                let scored: [Job] = raw.compactMap { r in
                    guard let m = matchEngine.score(r, profile), m.score >= profile.closeThreshold else { return nil }
                    return Job(id: "\(r.ats.rawValue):\(r.company.lowercased()):\(r.jobid)", company: r.company,
                        title: r.title, url: r.url, location: r.location, locFlags: locationFlags(r.location),
                        score: m.score, matched: m.matched, missing: m.missing, firstSeen: now, lastSeen: now,
                        postedAt: r.postedAt, status: .new, appliedDate: nil, notes: "")
                }
                let (merged, newMatches) = mergeJobs(existing: state.jobs, incoming: scored, now: now,
                                                     matchThreshold: profile.matchThreshold)
                state.$jobs.withLock { $0 = merged }
                return newMatches.isEmpty ? .none : .run { _ in await notifications.notify(newMatches) }
            case .checkLaunchAtLogin:
                state.launchAtLogin = loginItem.isEnabled()
                return .none
            case let .setLaunchAtLogin(on):
                loginItem.setEnabled(on)
                state.launchAtLogin = loginItem.isEnabled()
                return .none
            }
        }
    }
}
