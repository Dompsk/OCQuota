<div align="center">

# OCQuota

**Native macOS Menu Bar & Desktop Widget for monitoring OpenCode context tokens, reset timers, multi-provider quotas, and local AI tools.**

[![macOS](https://img.shields.io/badge/macOS-14.0%2B-000000?style=flat-square&logo=apple)](https://www.apple.com/macos/)
[![Swift](https://img.shields.io/badge/Swift-6.0-F05138?style=flat-square&logo=swift&logoColor=white)](https://swift.org)
[![Release](https://img.shields.io/github/v/tag/Dompsk/OCQuota?label=version&style=flat-square&color=blue)](https://github.com/Dompsk/OCQuota/tags)

*Hover-to-unfold `boring.notch`-style Obsidian Black Glass UI · Instant Desktop/CLI Model Sync · 4 Widget Styles*

</div>

---

## ✨ Features

- **Menu Bar Live Counter & Hover Unfurl (`boring.notch` style)**
  - Displays remaining context tokens and percentage right in your menu bar (e.g. `OC 1.0M · 97%`, `OC 97%`, or `OC 97% · AG 3h`).
  - **Hover to open**: Smooth 2-stage liquid spring unfold animation directly from the menu bar item; click to pin open, move away or press `Esc` to retract.
  - **Compact / Expanded Toggle**: Switch between a minimal 1-card summary and the full 3-tab dashboard anytime.
- **Fast Direct Local HTTP Client**
  - Connects directly to your running OpenCode server via `~/.local/state/opencode/service.json` (~1–18ms per endpoint, near-zero CPU/battery overhead), with automatic fallback to `opencode api get`.
- **Instant Model Sync (Desktop + CLI)**
  - Watches OpenCode Desktop (`drafts.sqlite`) and OpenCode CLI (`model.json`) every 2 seconds—switching models in the dropdown immediately recalculates context limits and remaining tokens without needing to send a prompt first.
- **3-Tab Dashboard**
  - **OpenCode**: Session switcher (Auto / CLI Current / recent sessions), remaining & used context tokens, token breakdown (`In / Cache / Out / Reason`), **Cache Hit %** badge, 1-click **Copy `/compact`**, low-context warning notifications, OpenCode Go & Console quota meters with `resetsAt` countdowns, today's per-model usage, and a **7-day activity bar chart**.
  - **Providers**: Live **OpenRouter** free daily request quota + UTC reset countdown & credit balance, **Google Gemini API** status & OpenCode daily usage, and **Ollama (Local)** server/model status.
  - **AI อื่นๆ (Other AI Tools)**: Interactive **Antigravity 5-hour rolling reset tracker** (auto-estimates from local session activity or manual 5h / exact clock time picker + macOS notification on reset), plus status & quick links for **Gemini CLI**, **Claude**, and **OpenCode**.
- **Desktop Widget (4 Selectable Styles)**
  - **Dynamic Island**: Floating pill (stays clear of `boring.notch`) with hover-to-expand spring animation.
  - **Classic**: Minimal translucent frosted-glass card with horizontal progress bar.
  - **Glass Ring**: Apple Glass / visionOS style with glowing circular progress ring and dual metric tiles.
  - **Neon HUD**: Dark monospaced developer telemetry card with 22-segment LED gauge bar.
  - Draggable anywhere (position persisted), adjustable opacity (`55%–100%`), **Compact / Expanded** sizing, and **Desktop level** vs **Always on Top (Floating)** pinning.
- **Built-in Settings (`⚙️`)**
  - Configure theme (`Black Glass` / `Frosted`), menu bar format, hover-to-open, refresh interval (`10s / 20s / 60s`), widget style & opacity, low-context alert threshold (`10%–30%`), **Launch at Login** (`SMAppService`), and 1-click **Restart** (`⌘⇧R`).

---

## 📋 Requirements

- **macOS 14.0+** (Sonoma or newer)
- **Swift 6 / Xcode Command Line Tools** (`xcode-select --install`)
- **[OpenCode](https://opencode.ai)** CLI or Desktop installed

---

## 🚀 Quick Install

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
Open the OCQuota menu → click **`⚙️` (Settings)** → toggle **`เปิดอัตโนมัติตอนเปิดเครื่อง` (Launch at Login)**, or add `~/Applications/OCQuota.app` in **System Settings → General → Login Items & Extensions**.

---

## 🎮 Usage & Shortcuts

| Action | How |
|---|---|
| **Peek / Open** | Hover over `OC ...` in the menu bar |
| **Pin Open / Close** | Click `OC ...` in the menu bar (or press `Esc` / click outside) |
| **Compact / Full View** | Click the `⤡` / `⤢` button in the top-right header |
| **Settings** | Click the `⚙️` button in the top-right header |
| **Refresh Now** | `⌘ + R` |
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
