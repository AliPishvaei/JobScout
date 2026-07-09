import SwiftUI
import AppKit
import ComposableArchitecture

struct MenuBarView: View {
    let store: StoreOf<AppFeature>
    @Environment(\.openWindow) private var openWindow

    private var topMatches: [Job] {
        store.jobs
            .filter { $0.status == .new }
            .sorted { $0.score > $1.score }
            .prefix(8)
            .map { $0 }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("JobScout").font(.headline)
                Spacer()
                if store.isPolling {
                    ProgressView().controlSize(.small)
                }
                Button("Poll now") { store.send(.pollTapped) }
                    .disabled(store.isPolling)
            }

            Divider()

            if topMatches.isEmpty {
                Text("No new matches").foregroundStyle(.secondary)
            } else {
                ForEach(topMatches) { job in
                    Button {
                        if let url = URL(string: job.url) { NSWorkspace.shared.open(url) }
                    } label: {
                        HStack(spacing: 8) {
                            Text("\(job.score)%").monospacedDigit().frame(width: 40, alignment: .leading)
                            VStack(alignment: .leading, spacing: 1) {
                                Text(job.company).font(.subheadline).bold()
                                Text(job.title).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                            }
                            Spacer()
                        }
                    }.buttonStyle(.plain)
                }
            }

            if !store.lastFeedErrors.isEmpty {
                Divider()
                Text("\(store.lastFeedErrors.count) feed error(s)")
                    .font(.caption).foregroundStyle(.red)
            }

            Divider()

            Toggle("Launch at login", isOn: Binding(
                get: { store.launchAtLogin },
                set: { store.send(.setLaunchAtLogin($0)) }))
                .toggleStyle(.checkbox)

            HStack {
                Button("Open JobScout") { open("main") }
                Button("Profile") { open("profile") }
                Button("Watchlist") { open("watchlist") }
                Spacer()
                Button("Quit") { NSApplication.shared.terminate(nil) }
            }
        }
        .padding()
        .frame(width: 340)
        .onAppear { store.send(.checkLaunchAtLogin) }
    }

    private func open(_ id: String) {
        NSApplication.shared.activate(ignoringOtherApps: true)
        openWindow(id: id)
    }
}

#if DEBUG
#Preview("Menu Bar") {
    @Shared(.jobs) var jobs: [Job] = []
    $jobs.withLock { $0 = Job.previewSamples }
    return MenuBarView(store: Store(initialState: AppFeature.State()) { AppFeature() })
}
#endif
