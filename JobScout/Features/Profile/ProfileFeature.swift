import Foundation
import ComposableArchitecture
@Reducer
struct ProfileFeature {
    @ObservableState struct State: Equatable {
        @Shared(.appConfig) var config: Config = loadDefaultConfig()
        var cvScan: CVScan?
        var addSelected: Set<String> = []
        var removeSelected: Set<String> = []
        var aiRunning = false
        var hasKey = false
        var aiStatus: String?
    }
    enum Action { case cvPicked(URL), addSkill(name: String, aliases: [String], have: Bool)
                  case removeSkill(name: String, have: Bool), setMatchThreshold(Int), setCloseThreshold(Int)
                  case toggleAdd(String), toggleRemove(String), applyCVReview, cancelCVReview, clearAllSkills
                  case setProvider(AIProvider), setAPIKey(String), checkKey, aiSkillsResponse([String]), aiFailed(String)
                  case setApplicantField(FormField, String), rescanContact, contactResponse(ApplicantProfile)
                  case exportForExtension }
    @Dependency(\.cvStore) var cvStore
    @Dependency(\.cvAnalyzer) var cvAnalyzer
    @Dependency(\.aiClient) var aiClient
    @Dependency(\.keychainClient) var keychain
    @Dependency(\.pasteboard) var pasteboard
    var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case let .cvPicked(url):
                if let cv = try? cvStore.save(url) { state.$config.withLock { $0.cv = cv } }
                let target = cvStore.currentURL() ?? url
                let scan = cvAnalyzer.analyze(target, state.config.profile)
                state.cvScan = scan
                state.addSelected = Set(scan.adds.map(\.name))
                state.removeSelected = Set(scan.unrelated)
                let provider = state.config.aiProvider ?? .none
                guard provider != .none else {
                    state.aiStatus = "AI off — pick a provider to also use AI extraction."
                    return .none
                }
                guard let key = keychain.get(provider.rawValue), !key.isEmpty else {
                    state.aiStatus = "AI (\(provider.rawValue)): no key saved."
                    return .none
                }
                state.aiRunning = true
                state.aiStatus = "Analyzing with \(provider.rawValue)…"
                return .run { send in
                    do {
                        let skills = try await aiClient.extractSkills(extractCVText(target), provider, key)
                        await send(.aiSkillsResponse(skills))
                    } catch {
                        await send(.aiFailed("\(error)"))
                    }
                }
            case let .toggleAdd(name):
                if state.addSelected.contains(name) { state.addSelected.remove(name) } else { state.addSelected.insert(name) }
                return .none
            case let .toggleRemove(name):
                if state.removeSelected.contains(name) { state.removeSelected.remove(name) } else { state.removeSelected.insert(name) }
                return .none
            case .applyCVReview:
                guard let scan = state.cvScan else { return .none }
                let adds = scan.adds.filter { state.addSelected.contains($0.name) }
                let removes = state.removeSelected
                state.$config.withLock { cfg in
                    for s in adds { cfg.profile.haveSkills[s.name] = s.aliases }
                    for name in removes { cfg.profile.haveSkills.removeValue(forKey: name) }
                }
                state.cvScan = nil; state.addSelected = []; state.removeSelected = []
                return .none
            case .cancelCVReview:
                state.cvScan = nil; state.addSelected = []; state.removeSelected = []
                return .none
            case .clearAllSkills:
                state.$config.withLock { $0.profile.haveSkills = [:] }
                return .none
            case let .setProvider(p):
                state.$config.withLock { $0.aiProvider = p }
                state.hasKey = !(keychain.get(p.rawValue) ?? "").isEmpty
                return .none
            case let .setAPIKey(k):
                let provider = state.config.aiProvider ?? .none
                keychain.set(provider.rawValue, k)
                state.hasKey = !(keychain.get(provider.rawValue) ?? "").isEmpty
                state.aiStatus = state.hasKey ? "Key saved to Keychain." : "Key could NOT be saved to Keychain."
                return .none
            case .checkKey:
                let provider = state.config.aiProvider ?? .none
                state.hasKey = !(keychain.get(provider.rawValue) ?? "").isEmpty
                return .none
            case let .aiSkillsResponse(skills):
                state.aiRunning = false
                let provider = (state.config.aiProvider ?? .none).rawValue
                guard var scan = state.cvScan else {
                    state.aiStatus = "AI (\(provider)): returned \(skills.count) skills."
                    return .none
                }
                let existing = Set(scan.adds.map { $0.name.lowercased() })
                let profileNames = Set(state.config.profile.haveSkills.keys.map { $0.lowercased() })
                let fresh = Set(skills
                    .map { $0.trimmingCharacters(in: .whitespaces).lowercased() }
                    .filter { !$0.isEmpty && !existing.contains($0) && !profileNames.contains($0) })
                for name in fresh {
                    scan.adds.append(SkillSuggestion(name: name, aliases: [name], source: .ai))
                    state.addSelected.insert(name)
                }
                scan.adds.sort { $0.name < $1.name }
                state.cvScan = scan
                state.aiStatus = "AI (\(provider)): \(skills.count) returned, \(fresh.count) new (badged)."
                return .none
            case let .aiFailed(msg):
                state.aiRunning = false
                state.aiStatus = "AI error: \(msg)"
                return .none
            case let .addSkill(name, aliases, have):
                state.$config.withLock { have ? ($0.profile.haveSkills[name] = aliases) : ($0.profile.missingSkills[name] = aliases) }; return .none
            case let .removeSkill(name, have):
                state.$config.withLock { _ = have ? $0.profile.haveSkills.removeValue(forKey: name) : $0.profile.missingSkills.removeValue(forKey: name) }; return .none
            case let .setMatchThreshold(v): state.$config.withLock { $0.profile.matchThreshold = v }; return .none
            case let .setCloseThreshold(v): state.$config.withLock { $0.profile.closeThreshold = v }; return .none
            case let .setApplicantField(field, newValue):
                state.$config.withLock {
                    var p = $0.applicant ?? ApplicantProfile()
                    switch field {
                    case .firstName: p.firstName = newValue
                    case .lastName: p.lastName = newValue
                    case .preferredName: p.preferredName = newValue
                    case .email: p.email = newValue
                    case .phone: p.phone = newValue
                    case .linkedIn: p.linkedIn = newValue
                    case .website: p.website = newValue
                    }
                    $0.applicant = p
                }
                return .none
            case .rescanContact:
                guard let url = cvStore.currentURL() else {
                    state.aiStatus = "No CV saved — import a CV first."
                    return .none
                }
                let text = extractCVText(url)
                let regexContact = extractContactRegex(from: text)
                let provider = state.config.aiProvider ?? .none
                guard provider != .none, let key = keychain.get(provider.rawValue), !key.isEmpty else {
                    return .send(.contactResponse(regexContact))
                }
                state.aiRunning = true
                state.aiStatus = "Reading contact info with \(provider.rawValue)…"
                return .run { send in
                    do {
                        let ai = try await aiClient.extractContact(text, provider, key)
                        await send(.contactResponse(merge(ai, over: regexContact)))
                    } catch {
                        await send(.contactResponse(regexContact))
                    }
                }
            case .exportForExtension:
                pasteboard.copy(applicantProfileJSON(state.config.applicant ?? ApplicantProfile()))
                state.aiStatus = "Profile JSON copied — paste it into the browser extension's Options."
                return .none
            case let .contactResponse(incoming):
                state.aiRunning = false
                state.$config.withLock {
                    var p = $0.applicant ?? ApplicantProfile()
                    if !incoming.firstName.isEmpty { p.firstName = incoming.firstName }
                    if !incoming.lastName.isEmpty { p.lastName = incoming.lastName }
                    if !incoming.preferredName.isEmpty { p.preferredName = incoming.preferredName }
                    if !incoming.email.isEmpty { p.email = incoming.email }
                    if !incoming.phone.isEmpty { p.phone = incoming.phone }
                    if !incoming.linkedIn.isEmpty { p.linkedIn = incoming.linkedIn }
                    if !incoming.website.isEmpty { p.website = incoming.website }
                    $0.applicant = p
                }
                state.aiStatus = "Contact info updated."
                return .none
            }
        }
    }
}

func applicantProfileJSON(_ profile: ApplicantProfile) -> String {
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
    guard let data = try? encoder.encode(profile), let string = String(data: data, encoding: .utf8) else { return "{}" }
    return string
}

private func merge(_ ai: ApplicantProfile, over base: ApplicantProfile) -> ApplicantProfile {
    var r = base
    if !ai.firstName.isEmpty { r.firstName = ai.firstName }
    if !ai.lastName.isEmpty { r.lastName = ai.lastName }
    if !ai.preferredName.isEmpty { r.preferredName = ai.preferredName }
    if !ai.email.isEmpty { r.email = ai.email }
    if !ai.phone.isEmpty { r.phone = ai.phone }
    if !ai.linkedIn.isEmpty { r.linkedIn = ai.linkedIn }
    if !ai.website.isEmpty { r.website = ai.website }
    return r
}
