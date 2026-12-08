<div align="center">

# OCQuota

**Native macOS Menu Bar App for monitoring OpenCode context tokens, burn rate, reset timers, multi-provider quotas, spend budgets, and AI model guides.**

[![CI](https://github.com/Dompsk/OCQuota/actions/workflows/ci.yml/badge.svg)](https://github.com/Dompsk/OCQuota/actions/workflows/ci.yml)
[![macOS](https://img.shields.io/badge/macOS-14.0%2B-000000?style=flat-square&logo=apple)](https://www.apple.com/macos/)
[![Swift](https://img.shields.io/badge/Swift-6.0-F05138?style=flat-square&logo=swift&logoColor=white)](https://swift.org)
[![License](https://img.shields.io/badge/License-MIT-green?style=flat-square)](LICENSE)
[![Release](https://img.shields.io/github/v/tag/Dompsk/OCQuota?label=version&style=flat-square&color=blue)](https://github.com/Dompsk/OCQuota/tags)

*Hover-to-unfold `boring.notch`-style Obsidian Black Glass UI · Realtime SSE + Model Cache · Universal Binary · Auto TH / EN*

</div>

---

## ✨ Features (v3.3)

- **Minimal Menu Bar Ring, Global Hotkey & Hover Unfurl (`boring.notch` style)**
  - Clean minimal readout with a crisp **mini circular progress ring** (`◯ 78%`, `OC 78%`, or `OC 778k · 78%`), or **hide from menu bar completely** and summon anytime with **`⌥ + ⇧ + O`** (zero Accessibility permissions required).
  - **Hover to open** with smooth 2-stage liquid spring unfurl, **Obsidian Black Glass** (monochrome default) & **Frosted Glass** themes, **Compact / Full** toggle, and custom **Obsidian Glass App Icon (`.icns`)**.
- **Context Burn Rate & Live Response Timer**
  - Estimates **how many turns remain** before the context window fills up (`~N turns left · ~Xk/turn`) using post-compaction prompt growth.
  - Tracks live response time (`⚡ 2.4s`) and output speed (`tok/s`) via OpenCode's SSE stream.
- **Fast Realtime SSE + In-Memory Model Cache**
  - Subscribes to OpenCode's local SSE stream (`/api/event`) for near-instant updates when responses finish, with automatic reconnect & polling fallback.
  - Caches `/api/model` (~300KB) in memory for 5 minutes while using direct local HTTP (`~/.local/state/opencode/service.json`, ~1–18ms per call) with `opencode api get` fallback.
- **Instant Model Sync (Desktop + CLI + New Draft Tabs)**
  - Watches OpenCode Desktop (`drafts.sqlite` including `draft:` tabs and session drafts) and OpenCode CLI (`model.json`) every 2 seconds—switching models immediately recalculates context limits and remaining tokens without sending a prompt first.
- **Clean 2-Tab Dashboard**
  - **OpenCode**: Session switcher (Auto / Draft / CLI / recent sessions), remaining & used context tokens, Burn Rate, Live Response Timer, token breakdown (`In / Cache / Out / Reason`), **Cache Hit %** badge, 1-click **Copy `/compact`**, OpenCode Go & Console quota meters with `resetsAt` countdowns, today's per-model usage, monthly spend tracker, and a **7-day activity bar chart**.
  - **Providers**: Live **OpenRouter** free daily request quota + UTC reset countdown & credit balance, **Google Gemini API**, **Ollama (Local)**, **LM Studio (Local `localhost:1234`)**, **DeepSeek API** (live `/user/balance` when configured), plus **OpenAI / Anthropic / Groq** cards automatically shown when active in OpenCode.
- **Built-in Model Guides (`คู่มือ` / `Guides`)**
  - Quick dropdown in the footer for both **Antigravity Model Guide** and **OpenCode Go & Free Model Guide**.
- **Monthly Spend Budget Alerts, Export & Auto TH/EN**
  - Set a monthly USD budget (`$10 – $200`) in `⚙️ Settings` to get macOS notifications at **80%** and **100%**.
  - **Export Usage Report** to **CSV** or **JSON** anytime from Settings or the `Consoles` menu.
  - Automatically defaults to **Thai** or **English** based on your macOS language (switchable anytime in `⚙️ Settings`), plus built-in **GitHub Release Update Checker** and **Launch at Login** (`SMAppService`).

---

## 📋 Requirements

- **macOS 14.0+** (Apple Silicon & Intel Universal Binary)
- **[OpenCode](https://opencode.ai)** CLI or Desktop installed
- *(Only if building from source)* **Swift 6 / Xcode Command Line Tools** (`xcode-select --install`)

---

## 🚀 Quick Install

### Option A: Download Pre-built Universal Release (`.zip`) — Recommended
1. Download `OCQuota-v*-macos-universal.zip` from **[GitHub Releases](https://github.com/Dompsk/OCQuota/releases)**.
2. Unzip and move `OCQuota.app` to `~/Applications/` (or `/Applications/`).
3. Since this open-source build is ad-hoc signed (not notarized through the Mac App Store), remove the macOS quarantine flag once before opening:
   ```sh
   xattr -cr ~/Applications/OCQuota.app
   open ~/Applications/OCQuota.app
   ```

### Option B: Build from Source
```sh
git clone https://github.com/Dompsk/OCQuota.git
cd OCQuota
./install.sh
```

`install.sh` builds a release binary, embeds `AppIcon.icns`, ad-hoc signs `~/Applications/OCQuota.app`, and launches it in your menu bar.

### Launch at Login
Open OCQuota → click **`⚙️` (Settings)** → toggle **Launch at Login** (`เปิดอัตโนมัติตอนเปิดเครื่อง`), or add `OCQuota.app` in **System Settings → General → Login Items & Extensions**.

---

## 🎮 Usage & Shortcuts

| Action | How |
|---|---|
| **Peek / Open** | Hover over `◯ 78%` in the menu bar |
| **Pin Open / Close** | Click `◯ 78%` in the menu bar (or press `Esc` / click outside) |
| **Global Hotkey (Any App / When Hidden)** | `⌥ + ⇧ + O` |
| **Compact / Full View** | Click the `⤡` / `⤢` button in the top-right header |
| **Model Guides (AG / OC)** | Click **`Guides`** (`คู่มือ`) in the footer |
| **Settings (TH / EN, Hide Menu Bar, Budget, Export)** | Click the `⚙️` button in the top-right header |
| **Refresh Now (bypasses model cache)** | `⌘ + R` |
| **Restart App** | `⌘ + ⇧ + R` |
| **Quit** | `⌘ + Q` |

---

## 🛠️ Development & Testing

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

---

## 📄 License

MIT License — see [LICENSE](LICENSE) for details.
