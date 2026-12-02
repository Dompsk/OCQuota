<div align="center">

# OCQuota

**Native macOS Menu Bar App for monitoring OpenCode context tokens, reset timers, multi-provider quotas, spend budgets, local AI coding tools, and Antigravity model selection.**

[![CI](https://github.com/Dompsk/OCQuota/actions/workflows/ci.yml/badge.svg)](https://github.com/Dompsk/OCQuota/actions/workflows/ci.yml)
[![macOS](https://img.shields.io/badge/macOS-14.0%2B-000000?style=flat-square&logo=apple)](https://www.apple.com/macos/)
[![Swift](https://img.shields.io/badge/Swift-6.0-F05138?style=flat-square&logo=swift&logoColor=white)](https://swift.org)
[![Release](https://img.shields.io/github/v/tag/Dompsk/OCQuota?label=version&style=flat-square&color=blue)](https://github.com/Dompsk/OCQuota/tags)

*Hover-to-unfold `boring.notch`-style Obsidian Black Glass UI · Realtime SSE + Model Cache · Antigravity Model Guide · TH / EN Support*

</div>

---

## ✨ Features (v3.2)

- **Menu Bar Mini Ring, Global Hotkey & Hover Unfurl (`boring.notch` style)**
  - Displays a crisp **mini circular progress ring** beside remaining context tokens and percentage (e.g. `◯ OC 1.0M · 97%`, `OC 97%`, or `OC 97% · AG 3h`).
  - **Hover to open** with smooth 2-stage liquid spring unfurl, **Global Hotkey (`⌥⇧O`)** from any app (zero Accessibility permissions needed), and custom **Obsidian Black Glass App Icon (`.icns`)**.
  - **Compact Mode + Inline Antigravity Quick Drawer**: Click the `✨ AG ~XX%` pill in compact view to expand Antigravity's remaining %, countdown, `Start 5h`, and `Calibrate %` right in place.
- **Context Burn Rate & Live Response Timer**
  - Estimates **how many turns remain** before the context window fills up (`~N turns left · ~Xk/turn`) using post-compaction prompt growth.
  - Tracks live response time (`⚡ 2.4s`) and output speed (`tok/s`) via OpenCode's SSE stream.
- **Realtime SSE Stream + In-Memory Model Catalog Cache**
  - Subscribes to OpenCode's local SSE stream (`/api/event`) for near-instant updates when responses complete, with automatic reconnect & polling fallback.
  - Caches `/api/model` (~300KB) in memory for 5 minutes while using direct local HTTP (`~/.local/state/opencode/service.json`, ~1–18ms per call) with `opencode api get` fallback.
- **Instant Model Sync (Desktop + CLI + New Draft Tabs)**
  - Watches OpenCode Desktop (`drafts.sqlite` including `draft:` tabs and session drafts) and OpenCode CLI (`model.json`) every 2 seconds—switching models immediately recalculates context limits and remaining tokens without sending a prompt first.
- **3-Tab Dashboard**
  - **OpenCode**: Session switcher (Auto / Draft / CLI / recent sessions), remaining & used context tokens, Burn Rate, Live Response Timer, token breakdown (`In / Cache / Out / Reason`), **Cache Hit %** badge, 1-click **Copy `/compact`**, OpenCode Go & Console quota meters with `resetsAt` countdowns, today's per-model usage, monthly spend tracker, and a **7-day activity bar chart**.
  - **Providers**: Live **OpenRouter** free daily request quota + UTC reset countdown & credit balance, **Google Gemini API**, **Ollama (Local)**, **LM Studio (Local `localhost:1234`)**, **DeepSeek API** (live `/user/balance` when configured), plus **OpenAI / Anthropic / Groq** cards automatically shown when active in OpenCode.
  - **AI Tools (`AI อื่นๆ`)**: Interactive **Antigravity 5-hour rolling reset tracker** with **Auto-Estimated %** from local 5h transcript turns + manual **Calibrate %** & quota reference presets (`40 / 80 / 150 / 300 turns`), plus read-only local scanners & quick links for **Claude Code** (`~/.claude/projects`), **Codex CLI** (`~/.codex/sessions`), **Gemini CLI**, **Claude.app**, and **OpenCode**.
- **Monthly Spend Budget Alerts & Export Reports**
  - Set a monthly USD budget (`$10 – $200`) in `⚙️ Settings` to track monthly OpenCode spend and get macOS notifications at **80%** and **100%**.
  - **Export Usage Report** to **CSV** or **JSON** anytime from Settings or the `Consoles` menu.
- **Built-in Antigravity Model Guide (`คู่มือ AG`)**
  - 1-click model comparison table right from the footer (or Antigravity card) with best-use guidance, quota-saving badges (`แนะนำให้ประหยัด`, `งานเบา`, `ตัวหลักที่แนะนำ`), and click-to-select active model tracking.
- **Bilingual Settings (`ไทย` / `EN`) & Built-in Update Checker**
  - Switch between Thai and English instantly inside `⚙️ Settings`, check for new GitHub Releases in 1 click, enable **Launch at Login** (`SMAppService`), and 1-click **Restart** (`⌘⇧R`).

---

## 📋 Requirements

- **macOS 14.0+** (Sonoma or newer)
- **Swift 6 / Xcode Command Line Tools** (`xcode-select --install`)
- **[OpenCode](https://opencode.ai)** CLI or Desktop installed

---

## 🚀 Quick Install

### Option A: Download Pre-built Release (`.zip`)
Download `OCQuota-v*-macos.zip` from **[GitHub Releases](https://github.com/Dompsk/OCQuota/releases)**, unzip, and move `OCQuota.app` to `~/Applications/`.

### Option B: Build from Source
```sh
git clone https://github.com/Dompsk/OCQuota.git
cd OCQuota
./install.sh
```

`install.sh` will:
1. Build a release binary (`swift build -c release`)
2. Stop any existing `OCQuota` instance
3. Install the app bundle to `~/Applications/OCQuota.app`
4. Launch `OCQuota` immediately in your menu bar

### Launch at Login
Open the OCQuota menu → click **`⚙️` (Settings)** → toggle **Launch at Login** (`เปิดอัตโนมัติตอนเปิดเครื่อง`), or add `~/Applications/OCQuota.app` in **System Settings → General → Login Items & Extensions**.

---

## 🎮 Usage & Shortcuts

| Action | How |
|---|---|
| **Peek / Open** | Hover over `OC ...` in the menu bar |
| **Pin Open / Close** | Click `OC ...` in the menu bar (or press `Esc` / click outside) |
| **Global Hotkey (Any App)** | `⌥ + ⇧ + O` |
| **Compact / Full View** | Click the `⤡` / `⤢` button in the top-right header |
| **Settings (TH / EN, Budget, Export)** | Click the `⚙️` button in the top-right header |
| **Refresh Now (bypasses model cache)** | `⌘ + R` |
| **Restart App** | `⌘ + ⇧ + R` |
| **Quit** | `⌘ + Q` |

---

## 🛠️ Architecture & Development

```text
Sources/
├── OCQuota/
│   ├── main.swift               # AppKit @main entry point & AppDelegate
│   ├── UsageStore.swift         # State, SSE watcher, polling, budget alerts, CSV/JSON export
│   ├── Localization.swift       # Thai / English language switcher & UI enums
│   ├── GlassComponents.swift    # Shared glass backdrop, bouncy button style & hover tracking
│   ├── GlobalHotkeyManager.swift # Carbon global hotkey (⌥⇧O)
│   ├── MenuBarController.swift  # Status item ring, hover overlay & boring.notch 2-stage liquid unfurl
│   ├── PopoverView.swift        # 3-tab glass dashboard & compact view with AG quick drawer
│   ├── AntigravityGuideView.swift # Built-in Antigravity model comparison & quota guide
│   └── SettingsView.swift       # Built-in settings (Language, Theme, Alerts, Budget, Export, Updates)
├── OCQuotaCore/
│   ├── Core.swift               # Token/model types & ContextMath
│   ├── Snapshot.swift           # UsageSnapshot, ProviderFormatter, QuotaFormatter, AntigravityTracker
│   ├── Loader.swift             # Direct local HTTP, ModelCatalogCache (5m TTL), LocalOpenCodeStateReader
│   ├── EventStream.swift        # OpenCode SSE (/api/event) real-time subscriber
│   ├── LocalAgentScanner.swift  # Read-only Claude Code & Codex CLI local JSONL usage scanners
│   └── Analytics.swift          # Monthly BudgetEvaluator & UsageReportExporter (CSV / JSON)
└── OCQuotaTests/
    └── main.swift               # Standalone unit test suite (no Xcode/XCTest required)
```

```sh
# Run standalone unit tests (no Xcode / XCTest required)
swift run OCQuotaTests

# Test against your live local OpenCode server
swift run OCQuotaTests -- --live

# Release build only
swift build -c release
```

---

## 🗑️ Uninstall

```sh
pkill -x OCQuota 2>/dev/null || true
rm -rf "$HOME/Applications/OCQuota.app"
```
