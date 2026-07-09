import Foundation
import ComposableArchitecture

private func appSupportURL(_ file: String) -> URL {
    let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("JobScout", isDirectory: true)
    try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    return dir.appendingPathComponent(file)
}

func loadDefaultConfig() -> Config {
    let url = Bundle.main.url(forResource: "default-config", withExtension: "json")!
    return try! JSONDecoder().decode(Config.self, from: Data(contentsOf: url))
}

extension SharedReaderKey where Self == FileStorageKey<[Job]>.Default {
    static var jobs: Self { Self[.fileStorage(appSupportURL("jobs.json")), default: []] }
}
extension SharedReaderKey where Self == FileStorageKey<Config>.Default {
    static var appConfig: Self { Self[.fileStorage(appSupportURL("config.json")), default: loadDefaultConfig()] }
}
extension SharedReaderKey where Self == FileStorageKey<Date?>.Default {
    static var lastPolled: Self { Self[.fileStorage(appSupportURL("lastPolled.json")), default: nil] }
}
