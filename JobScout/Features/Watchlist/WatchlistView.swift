import SwiftUI
import ComposableArchitecture

struct WatchlistView: View {
    @Bindable var store: StoreOf<WatchlistFeature>
    @State private var newName = ""
    @State private var newSlug = ""
    @State private var newATS: ATS = .greenhouse

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Watchlist").font(.title2).bold()

            List {
                ForEach(store.config.watchlist) { company in
                    CompanyRow(
                        company: company,
                        result: store.verifyResults[company.id],
                        onEdit: { store.send(.editCompany(id: company.id, $0)) },
                        onVerify: { store.send(.verify(company.id)) },
                        onRemove: { store.send(.removeCompany(company.id)) })
                }
            }

            Divider()

            HStack {
                TextField("Name", text: $newName)
                Picker("ATS", selection: $newATS) {
                    ForEach(ATS.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }.labelsHidden().frame(width: 120)
                TextField("Slug", text: $newSlug)
                Button("Add") {
                    store.send(.addCompany(Company(name: newName, ats: newATS, slug: newSlug)))
                    newName = ""
                    newSlug = ""
                }.disabled(newName.trimmingCharacters(in: .whitespaces).isEmpty
                           || newSlug.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .padding()
        .frame(minWidth: 560, minHeight: 480)
    }
}

private struct CompanyRow: View {
    let company: Company
    let result: VerifyResult?
    let onEdit: (Company) -> Void
    let onVerify: () -> Void
    let onRemove: () -> Void

    @State private var name = ""
    @State private var slug = ""
    @State private var ats: ATS = .greenhouse

    var body: some View {
        HStack {
            TextField("Name", text: $name).onSubmit(commit)
            Picker("ATS", selection: $ats) {
                ForEach(ATS.allCases, id: \.self) { Text($0.rawValue).tag($0) }
            }.labelsHidden().frame(width: 120).onChange(of: ats) { commit() }
            TextField("Slug", text: $slug).onSubmit(commit)
            Button("Verify", action: onVerify)
            resultLabel.frame(width: 90, alignment: .leading)
            Button(role: .destructive, action: onRemove) {
                Image(systemName: "trash")
            }.buttonStyle(.borderless)
        }
        .onAppear {
            name = company.name
            slug = company.slug
            ats = company.ats
        }
    }

    @ViewBuilder
    private var resultLabel: some View {
        switch result {
        case let .ok(count):
            Text("OK (\(count))").font(.caption).foregroundStyle(.green)
        case let .dead(message):
            Text(message).font(.caption).foregroundStyle(.red).lineLimit(1)
        case nil:
            Color.clear
        }
    }

    private func commit() {
        onEdit(Company(name: name, ats: ats, slug: slug))
    }
}

#if DEBUG
#Preview("Watchlist") {
    WatchlistView(store: Store(initialState: WatchlistFeature.State()) { WatchlistFeature() })
}
#endif
