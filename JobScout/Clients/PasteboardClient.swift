import AppKit
import ComposableArchitecture

struct PasteboardClient {
    var copy: @Sendable (String) -> Void
}

extension PasteboardClient: DependencyKey {
    static let liveValue = PasteboardClient(copy: { text in
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
    })
    static let testValue = PasteboardClient(copy: { _ in })
}

extension DependencyValues {
    var pasteboard: PasteboardClient { get { self[PasteboardClient.self] } set { self[PasteboardClient.self] = newValue } }
}
