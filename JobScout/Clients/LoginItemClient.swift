import Foundation
import ServiceManagement
import ComposableArchitecture

struct LoginItemClient {
    var isEnabled: @Sendable () -> Bool
    var setEnabled: @Sendable (Bool) -> Void
}
extension LoginItemClient: DependencyKey {
    static let liveValue = LoginItemClient(
        isEnabled: { SMAppService.mainApp.status == .enabled },
        setEnabled: { on in do { if on { try SMAppService.mainApp.register() }
            else { try SMAppService.mainApp.unregister() } } catch { } })
    static let testValue = LoginItemClient(isEnabled: { false }, setEnabled: { _ in })
}
extension DependencyValues {
    var loginItemClient: LoginItemClient { get { self[LoginItemClient.self] } set { self[LoginItemClient.self] = newValue } }
}
