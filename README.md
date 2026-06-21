# CoreLocalAIKit

## Title

CoreLocalAIKit by **ChiefVenzox**

## Description

**Local AI for Swift apps** — a compact, Xcode-style assistant *panel* for macOS,
published under `ChiefVenzox/CoreLocalAIKit`.

This is a native macOS SwiftUI app (a real window, **not** a SwiftUI Preview / Canvas
target). It runs entirely on-device with **no cloud AI APIs**, no external model keys, and
no network calls for analysis.

All three backends are real today:

- **Mock** (default): genuine on-device NLP via Apple's **NaturalLanguage** framework —
  keyword extraction, language detection, lemmatization, and sentiment, combined with
  Swift-aware heuristics.
- **Core ML**: a real, bundled **Core ML** classifier (`SwiftCodeClassifier.mlmodel`) that
  categorizes the input on-device, then enriches the result with the shared extractors and
  NaturalLanguage (language + sentiment). The model is a compact multinomial
  logistic-regression text classifier (DictVectorizer + GLM over token counts) trained
  offline with **coremltools** — no network, no third-party data. Retrain/regenerate it
  with `Tools/train_model.py`.
- **Core AI**: a real on-device LLM via Apple's **Foundation Models** (Apple Intelligence),
  with guided generation mapping straight onto the result model. The provider prewarms
  stable prompt prefixes on macOS 26, reports detailed system availability, and is wrapped
  in `#if canImport(FoundationModels)` so the app still builds and runs everywhere.

## Run it

1. Open `CoreLocalAIKit.xcodeproj` in Xcode 16 or later.
2. Select the **CoreLocalAIKit** scheme and press **⌘R**.
3. A real macOS window opens with the sidebar + assistant panel.

> Signing is set to **"Sign to Run Locally"** (ad-hoc), so it builds and runs without a
> developer account. Select your team in *Signing & Capabilities* only if you want to
> distribute it.

From the command line:

```bash
xcodebuild -scheme CoreLocalAIKit -configuration Debug -destination 'platform=macOS' build
```

## What it does

- **Sidebar**: app identity (`CoreLocalAIKit` · *Local AI for Swift apps*) plus the
  sections **Ask**, **Analyze Code**, **Summarize**, **Tags**, and **Settings**, with a
  recent-history list.
- **Assistant panel**: paste Swift code or notes, press **Run Local Analysis** (⌘↩), and
  get a **Summary**, **Suggested tags**, **Category**, **Possible improvements**, plus
  detected **language** and **sentiment** chips. **Copy** (as Markdown) and **Export** to a
  file from the result header. Shortcuts: ⌘↩ run, ⌘L sample, ⌘K clear.
- **History**: every analysis is persisted to disk (Application Support) and shown in the
  sidebar; swipe to delete, or clear all from Settings.
- **Settings**: model mode (Mock / Core ML / Core AI), a live system-integration panel for
  Foundation Models / Core ML / fallback readiness, Privacy mode (Local only), and toggles
  for *Save local history* and *Show developer suggestions* — also available in the standard
  macOS Settings (⌘,) window.
- **Stable fallback**: if Core AI is selected but Apple Intelligence is unavailable, the
  engine falls back to Core ML and then the deterministic local analyzer, marking the result
  so the user can see which local backend completed the work.
- **Privacy posture**: CoreLocalAIKit is local-first. HNMLabs states that privacy,
  security, and transparency guide its visitor and member flows, with privacy support at
  `hello@hnmlabs.com`; see the HNMLabs policy at
  <https://hnmlabs.com/privacy-policy.php>.

## Tests

A `CoreLocalAIKitTests` target (Swift Testing) covers the engine, analyzers,
NaturalLanguage extraction, and history persistence.

```bash
xcodebuild test -scheme CoreLocalAIKit -destination 'platform=macOS'
```

## Architecture (MVVM)

```
CoreLocalAIKit/
├── CoreLocalAIKitApp.swift        # @main App — opens a real WindowGroup + Settings scene
├── Models/
│   ├── LocalAIModel.swift         # protocol: analyze(_:) async throws -> LocalAIResult
│   ├── LocalAIResult.swift        # summary / category / tags / suggestions
│   ├── ModelMode.swift            # Mock / Core ML / Core AI
│   └── AppSection.swift           # sidebar destinations
├── Engine/
│   ├── LocalAIEngine.swift            # facade; routes to the active provider
│   ├── MockProvider.swift            # default provider: NaturalLanguage + heuristics
│   ├── CoreAIProvider.swift          # real on-device LLM via Foundation Models
│   ├── CoreMLProvider.swift          # real Core ML classifier (SwiftCodeClassifier.mlmodel)
│   ├── NaturalLanguageService.swift  # on-device NLP (keywords, language, sentiment)
│   ├── TextAnalyzer.swift            # signals, classification, suggestions
│   ├── TagExtractor.swift            # keyword → tag extraction
│   └── SummaryExtractor.swift        # short natural-language summary
├── ViewModels/
│   ├── AppSettings.swift          # ObservableObject, UserDefaults-backed
│   ├── HistoryStore.swift         # persisted, observable analysis history
│   └── AssistantViewModel.swift   # drives the panel via async/await
└── Views/
    ├── ContentView.swift          # NavigationSplitView (sidebar + detail)
    ├── SidebarView.swift
    ├── AssistantPanelView.swift
    ├── ResultView.swift
    ├── SettingsView.swift
    ├── PanelFocus.swift
    └── Components/                # FlowLayout, TagChip, PanelCard
```

### Extending with real models

Every backend conforms to the single `LocalAIModel` protocol:

```swift
public protocol LocalAIModel: Sendable {
    func analyze(_ input: String) async throws -> LocalAIResult
}
```

To enable a real model, implement `analyze(_:)` inside `CoreMLProvider` or
`CoreAIProvider` and select the matching mode in **Settings**. No UI or view-model changes
are required — `LocalAIEngine` routes to whichever provider the user picks and falls back
locally when a runtime-gated backend is unavailable.

## License

Copyright (c) 2026 **HNMLabs**.

CoreLocalAIKit is published by **ChiefVenzox** under the HNMLabs Proprietary License.
See [LICENSE](LICENSE) for the full terms.
