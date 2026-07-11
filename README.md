# JobScout

A native macOS menu-bar app that discovers newly-posted iOS engineering roles early, scores each posting against your CV, and surfaces the strong matches with notifications — so you can apply while a job is still fresh.

Built with **SwiftUI** and **The Composable Architecture (TCA)**.

> ⚠️ Personal project / portfolio piece. It polls companies' public ATS feeds (Greenhouse, Lever, Ashby); those are unofficial endpoints and can change at any time.

## Features

- **Early detection** — polls a watchlist of company ATS feeds every 15 minutes (and on demand), for the app's whole lifetime, from the menu bar.
- **CV-based matching** — scores each posting against an editable skills profile; keeps matches ≥ 85% (with a "close" bucket ≥ 72%).
- **CV import + skill reconciliation** — import your CV (PDF/text); the app suggests skills to add (with an optional AI pass) and flags profile skills not found in the CV, for a quick review-and-apply.
- **Notifications** — a tappable alert for each new high match; tap opens the posting.
- **Application auto-fill** — a companion Safari/Chrome extension fills Greenhouse application forms from your CV-derived contact profile; export the profile from the app with one click.
- **Tracking** — per-role status (New / Applied / Skipped) with one-tap toggles, persisted across launches.
- **Grouped by posting date** — "Today" and dated sections across all filters.
- **Launch at login** — optional, via `SMAppService`.

## Architecture

Unidirectional, value-typed state via TCA. Side effects are isolated behind injected, mockable dependency clients.

- `AppFeature` — root: owns shared state, drives the poll loop, orchestrates poll → match → merge → notify.
- `JobsListFeature` / `ProfileFeature` / `WatchlistFeature` — screen reducers.
- **Clients** (`@Dependency`): `PollClient` (ATS adapters + verify), `MatchEngine` (pure scorer), `NotificationClient`, `LoginItemClient`, `CVStore`, `CVAnalyzer`, `AIClient`, `KeychainClient`, `PasteboardClient`.
- **Persistence**: `@Shared(.fileStorage)` for jobs + config; API keys live in the **Keychain**, never on disk.

## Matching

`MatchEngine` is a pure function: it gates to genuine iOS engineering roles (title/tech signals, excluding Android-only and non-engineering titles) and scores by the share of a posting's mentioned skills that your profile covers. Fully unit-tested.

## AI skill extraction (optional)

Bring your own key for **OpenAI**, **Anthropic (Claude)**, or **Google (Gemini)**. When enabled, the imported CV's text is sent to the chosen provider to extract skills, which merge into the review (AI-found skills are badged). Keys are stored in the macOS Keychain.

**Privacy:** nothing leaves your Mac unless you enable a provider — then only the CV text goes to that one provider, using your own key.

## Browser extension (application auto-fill)

A WebExtension (Manifest V3) that fills Greenhouse application forms from your contact profile. One shared source in `extension/` runs in both browsers:

- **Safari** — bundled as a Web Extension target inside the app (App Store-shippable).
- **Chrome** — load the `extension/` folder unpacked, or zip it for the Chrome Web Store.

It's self-contained: the profile lives in the extension's own storage, edited on its options page. The app's Profile screen has **Export for extension**, which copies your `ApplicantProfile` as JSON to paste in. The popup's **Fill this application** button populates name, email, phone, LinkedIn, and website; résumé upload and demographic questions stay manual.

Pure logic (field mapping, JSON parsing) is unit-tested with Node's built-in runner:

```bash
node --test extension/tests/
```

## Requirements

- macOS 14+
- Xcode 26+
- Dependency: [swift-composable-architecture](https://github.com/pointfreeco/swift-composable-architecture) (SPM)

## Build & run

```bash
open JobScout.xcodeproj
# Select the "JobScout" scheme → ⌘R
```

The app runs from the menu bar (look for the icon in the top bar). Open the main window, Profile, and Watchlist from the menu.

## Tests & CI

```bash
xcodebuild test -project JobScout.xcodeproj -scheme JobScout \
  -destination 'platform=macOS' -only-testing:JobScoutTests
```

- **Unit tests** — matching engine, feed parsers, reducers (`TestStore`).
- **Render snapshot tests** — each screen is rendered via SwiftUI's built-in `ImageRenderer` and asserted to produce a valid bitmap (dependency-free, CI-stable).
- **GitHub Actions** (`.github/workflows/ci.yml`) — Build & Test + SwiftLint on every push to `main` and every pull request.

## License

MIT — see [LICENSE](LICENSE).
