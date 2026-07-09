import SwiftUI
import ComposableArchitecture

struct JobsListView: View {
    @Bindable var store: StoreOf<JobsListFeature>
    var body: some View {
        VStack {
            HStack {
                Picker("Filter", selection: $store.filter.sending(\.setFilter)) {
                    Text("New").tag(JobsListFeature.State.Filter.new); Text("Applied").tag(JobsListFeature.State.Filter.applied)
                    Text("Skipped").tag(JobsListFeature.State.Filter.skipped); Text("All").tag(JobsListFeature.State.Filter.all)
                }
                .pickerStyle(.segmented)
                Spacer()
                Image(systemName: "clock.arrow.circlepath").foregroundStyle(.secondary)
                if let last = store.lastPolled {
                    (Text("Updated ") + Text(last, style: .relative) + Text(" ago"))
                        .font(.caption).foregroundStyle(.secondary)
                } else {
                    Text("Not fetched yet").font(.caption).foregroundStyle(.secondary)
                }
            }.padding()

            List {
                ForEach(sections(store.visible), id: \.title) { section in
                    Section(section.title) {
                        ForEach(section.jobs) { job in
                            row(job)
                        }
                    }
                }
            }
        }.padding()
    }

    @ViewBuilder
    private func row(_ job: Job) -> some View {
        HStack {
            Text("\(job.score)%").monospacedDigit().frame(width: 44)
            VStack(alignment: .leading) {
                Text("\(job.company) — \(job.title)").font(.headline)
                Text("\(job.matched.count) skills · \(job.locFlags.joined(separator: ","))").font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            Button("Open") { store.send(.open(job)) }
            if job.status == .applied {
                Button("✓ Applied") { store.send(.reopen(job.id)) }
                    .buttonStyle(.borderedProminent).tint(.green)
            } else {
                Button("Applied") { store.send(.markApplied(job.id)) }
                    .buttonStyle(.bordered)
            }
            if job.status == .skipped {
                Button("✓ Skipped") { store.send(.reopen(job.id)) }
                    .buttonStyle(.borderedProminent).tint(.orange)
            } else {
                Button("Skip") { store.send(.skip(job.id)) }
                    .buttonStyle(.bordered)
            }
        }
    }

    private func sections(_ jobs: [Job]) -> [(title: String, jobs: [Job])] {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        let groups = Dictionary(grouping: jobs) { cal.startOfDay(for: $0.postedAt ?? $0.firstSeen) }
        return groups.keys.sorted(by: >).map { day in
            (title: day == today ? "Today" : dayLabel(day), jobs: groups[day] ?? [])
        }
    }

    private func dayLabel(_ date: Date) -> String {
        let cal = Calendar.current
        let day = cal.component(.day, from: date)
        let ordinal = NumberFormatter(); ordinal.numberStyle = .ordinal
        let dayStr = ordinal.string(from: NSNumber(value: day)) ?? "\(day)"
        let month = DateFormatter(); month.dateFormat = "MMMM"
        let monthStr = month.string(from: date)
        let year = cal.component(.year, from: date)
        let curYear = cal.component(.year, from: Date())
        return year == curYear ? "\(dayStr) \(monthStr)" : "\(dayStr) \(monthStr) \(year)"
    }
}

#if DEBUG
#Preview("Jobs") {
    @Shared(.jobs) var jobs: [Job] = []
    $jobs.withLock { $0 = Job.previewSamples }
    @Shared(.lastPolled) var lastPolled: Date? = nil
    $lastPolled.withLock { $0 = Date() }
    var state = JobsListFeature.State()
    state.filter = .all
    return JobsListView(store: Store(initialState: state) { JobsListFeature() })
        .frame(width: 640, height: 420)
}
#endif
