import SwiftUI
import UniformTypeIdentifiers
import ComposableArchitecture

struct ProfileView: View {
    @Bindable var store: StoreOf<ProfileFeature>
    @State private var showImporter = false
    @State private var newSkillName = ""
    @State private var newSkillAliases = ""
    @State private var newSkillHave = true
    @State private var apiKey = ""

    var body: some View {
        Form {
            Section("CV") {
                HStack {
                    Button("Import CV…") { showImporter = true }
                    if let cv = store.config.cv {
                        Text(cv.filename).foregroundStyle(.secondary)
                    } else {
                        Text("No CV imported").foregroundStyle(.secondary)
                    }
                }
            }

            Section("AI skill extraction (optional)") {
                Picker("Provider", selection: Binding(
                    get: { store.config.aiProvider ?? .none },
                    set: { store.send(.setProvider($0)) })) {
                    Text("Off").tag(AIProvider.none)
                    Text("OpenAI").tag(AIProvider.openai)
                    Text("Claude").tag(AIProvider.claude)
                    Text("Gemini").tag(AIProvider.gemini)
                }
                if (store.config.aiProvider ?? .none) != .none {
                    SecureField("API key", text: $apiKey).onSubmit { store.send(.setAPIKey(apiKey)) }
                    HStack {
                        Button("Save key") { store.send(.setAPIKey(apiKey)) }
                        if store.hasKey {
                            Label("Key saved", systemImage: "checkmark.circle.fill")
                                .foregroundStyle(.green).font(.caption)
                        }
                        Spacer()
                        Link("Get a key", destination: keyURL(store.config.aiProvider ?? .none))
                    }
                }
                if store.aiRunning {
                    HStack {
                        ProgressView().controlSize(.small)
                        Text("Analyzing CV with AI…").font(.caption).foregroundStyle(.secondary)
                    }
                }
                if let status = store.aiStatus {
                    Text(status).font(.caption).foregroundStyle(.secondary).textSelection(.enabled)
                }
            }

            if let scan = store.cvScan {
                Section("Review CV skills") {
                    if scan.adds.isEmpty && scan.unrelated.isEmpty {
                        Text("No changes suggested from this CV.").foregroundStyle(.secondary)
                    }
                    if !scan.adds.isEmpty {
                        Text("Found in CV — check to add").font(.caption).foregroundStyle(.secondary)
                        ForEach(scan.adds) { s in
                            Toggle(isOn: Binding(
                                get: { store.addSelected.contains(s.name) },
                                set: { _ in store.send(.toggleAdd(s.name)) })) {
                                HStack(spacing: 6) {
                                    if s.source == .ai { aiBadge }
                                    Text(s.name)
                                }
                            }.toggleStyle(.checkbox)
                        }
                    }
                    if !scan.unrelated.isEmpty {
                        Text("Not in CV — check to remove").font(.caption).foregroundStyle(.secondary)
                        ForEach(scan.unrelated, id: \.self) { name in
                            Toggle(isOn: Binding(
                                get: { store.removeSelected.contains(name) },
                                set: { _ in store.send(.toggleRemove(name)) })) {
                                Text(name).foregroundStyle(.red)
                            }.toggleStyle(.checkbox)
                        }
                    }
                    HStack {
                        Button("Apply changes") { store.send(.applyCVReview) }
                            .buttonStyle(.borderedProminent)
                        Button("Cancel") { store.send(.cancelCVReview) }
                    }
                }
            }

            Section("Contact (for application auto-fill)") {
                let a = store.config.applicant ?? ApplicantProfile()
                LabeledContent("First name") {
                    TextField("", text: Binding(get: { a.firstName },
                                                set: { store.send(.setApplicantField(.firstName, $0)) }))
                }
                LabeledContent("Last name") {
                    TextField("", text: Binding(get: { a.lastName },
                                                set: { store.send(.setApplicantField(.lastName, $0)) }))
                }
                LabeledContent("Preferred name") {
                    TextField("", text: Binding(get: { a.preferredName },
                                                set: { store.send(.setApplicantField(.preferredName, $0)) }))
                }
                LabeledContent("Email") {
                    TextField("", text: Binding(get: { a.email },
                                                set: { store.send(.setApplicantField(.email, $0)) }))
                }
                LabeledContent("Phone") {
                    TextField("", text: Binding(get: { a.phone },
                                                set: { store.send(.setApplicantField(.phone, $0)) }))
                }
                LabeledContent("LinkedIn") {
                    TextField("", text: Binding(get: { a.linkedIn },
                                                set: { store.send(.setApplicantField(.linkedIn, $0)) }))
                }
                LabeledContent("Website") {
                    TextField("", text: Binding(get: { a.website },
                                                set: { store.send(.setApplicantField(.website, $0)) }))
                }
                Button("Re-scan CV for contact info") { store.send(.rescanContact) }
                Button("Export for extension") { store.send(.exportForExtension) }
            }

            Section("Thresholds") {
                Stepper(
                    "Match threshold: \(store.config.profile.matchThreshold)%",
                    value: Binding(
                        get: { store.config.profile.matchThreshold },
                        set: { store.send(.setMatchThreshold($0)) }),
                    in: 0...100)
                Stepper(
                    "Close threshold: \(store.config.profile.closeThreshold)%",
                    value: Binding(
                        get: { store.config.profile.closeThreshold },
                        set: { store.send(.setCloseThreshold($0)) }),
                    in: 0...100)
            }

            Section("Have skills") {
                if !store.config.profile.haveSkills.isEmpty {
                    Button("Clear all skills", role: .destructive) { store.send(.clearAllSkills) }
                }
                skillRows(store.config.profile.haveSkills, have: true)
            }

            Section("Missing skills") {
                skillRows(store.config.profile.missingSkills, have: false)
            }

            Section("Add skill") {
                TextField("Name", text: $newSkillName)
                TextField("Aliases (comma-separated)", text: $newSkillAliases)
                Picker("Type", selection: $newSkillHave) {
                    Text("Have").tag(true)
                    Text("Missing").tag(false)
                }.pickerStyle(.segmented)
                Button("Add skill") {
                    let parsed = newSkillAliases
                        .split(separator: ",")
                        .map { $0.trimmingCharacters(in: .whitespaces) }
                        .filter { !$0.isEmpty }
                    let aliases = parsed.isEmpty ? [newSkillName] : parsed
                    store.send(.addSkill(name: newSkillName, aliases: aliases, have: newSkillHave))
                    newSkillName = ""
                    newSkillAliases = ""
                }.disabled(newSkillName.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .formStyle(.grouped)
        .padding()
        .frame(minWidth: 420, minHeight: 480)
        .fileImporter(
            isPresented: $showImporter,
            allowedContentTypes: [.pdf, .plainText, .rtf]
        ) { result in
            if case let .success(url) = result {
                store.send(.cvPicked(url))
            }
        }
        .onAppear { store.send(.checkKey) }
    }

    private var aiBadge: some View {
        Text("AI")
            .font(.caption2).bold()
            .padding(.horizontal, 5).padding(.vertical, 1)
            .background(Color.accentColor.opacity(0.18))
            .foregroundStyle(Color.accentColor)
            .clipShape(RoundedRectangle(cornerRadius: 4))
    }

    private func keyURL(_ p: AIProvider) -> URL {
        switch p {
        case .openai: return URL(string: "https://platform.openai.com/api-keys")!
        case .claude: return URL(string: "https://console.anthropic.com/settings/keys")!
        case .gemini: return URL(string: "https://aistudio.google.com/app/apikey")!
        case .none: return URL(string: "https://example.com")!
        }
    }

    @ViewBuilder
    private func skillRows(_ skills: [String: [String]], have: Bool) -> some View {
        if skills.isEmpty {
            Text("None").foregroundStyle(.secondary)
        } else {
            ForEach(skills.keys.sorted(), id: \.self) { key in
                HStack {
                    VStack(alignment: .leading) {
                        Text(key).font(.headline)
                        Text((skills[key] ?? []).joined(separator: ", "))
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button(role: .destructive) {
                        store.send(.removeSkill(name: key, have: have))
                    } label: {
                        Image(systemName: "trash")
                    }.buttonStyle(.borderless)
                }
            }
        }
    }
}

#if DEBUG
#Preview("Profile") {
    ProfileView(store: Store(initialState: ProfileFeature.State()) { ProfileFeature() })
}
#endif
