import Foundation
import ComposableArchitecture
struct CVStore { var save: @Sendable (URL) throws -> StoredCV; var currentURL: @Sendable () -> URL? }
extension CVStore: DependencyKey {
    static let liveValue = {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("JobScout", isDirectory: true)
        return CVStore(
            save: { picked in
                try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
                let dest = dir.appendingPathComponent("CV_" + picked.lastPathComponent)
                if FileManager.default.fileExists(atPath: dest.path) { try FileManager.default.removeItem(at: dest) }
                let scoped = picked.startAccessingSecurityScopedResource()
                defer { if scoped { picked.stopAccessingSecurityScopedResource() } }
                try FileManager.default.copyItem(at: picked, to: dest)
                return StoredCV(filename: dest.lastPathComponent, importedAt: Date())
            },
            currentURL: { (try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil))?
                .first { $0.lastPathComponent.hasPrefix("CV_") } })
    }()
    static let testValue = CVStore(save: { StoredCV(filename: $0.lastPathComponent, importedAt: .distantPast) },
                                   currentURL: { nil })
}
extension DependencyValues { var cvStore: CVStore { get { self[CVStore.self] } set { self[CVStore.self] = newValue } } }
