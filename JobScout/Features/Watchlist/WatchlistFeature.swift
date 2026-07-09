import Foundation
import ComposableArchitecture
@Reducer
struct WatchlistFeature {
    @ObservableState struct State: Equatable {
        @Shared(.appConfig) var config: Config = loadDefaultConfig()
        var verifyResults: [String: VerifyResult] = [:]
    }
    enum Action { case addCompany(Company), removeCompany(Company.ID), editCompany(id: Company.ID, Company)
                  case verify(Company.ID), verifyResponse(Company.ID, VerifyResult) }
    @Dependency(\.pollClient) var pollClient
    var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case let .addCompany(c): state.$config.withLock { $0.watchlist.append(c) }; return .none
            case let .removeCompany(id): state.$config.withLock { $0.watchlist.removeAll { $0.id == id } }; return .none
            case let .editCompany(id, c): state.$config.withLock { if let i = $0.watchlist.firstIndex(where: { $0.id == id }) { $0.watchlist[i] = c } }; return .none
            case let .verify(id):
                guard let c = state.config.watchlist.first(where: { $0.id == id }) else { return .none }
                return .run { send in await send(.verifyResponse(id, await pollClient.verify(c))) }
            case let .verifyResponse(id, r): state.verifyResults[id] = r; return .none
            }
        }
    }
}
