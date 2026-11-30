# OCQuota (v2.0)

Native macOS menu bar app & Desktop Widget for monitoring **OpenCode** context tokens, reset timers, 7-day activity, multi-provider quotas (**OpenRouter**, **Google Gemini**, **Ollama**), and local AI tools (**Antigravity**, **Gemini CLI**, **Claude**).

## Features

- **Fast Direct Local HTTP Client**: Connects directly to the running OpenCode server via `~/.local/state/opencode/service.json` (~20ms refresh, near-zero CPU/battery overhead), with automatic fallback to `opencode api get`.
- **Customizable Menu Bar Counter**: Choose between **Full** (`OC 956k · 91%`), **Compact** (`OC 91%`), or **Combined with Antigravity** (`OC 91% · AG 3h`).
- **Instant Model Sync (Desktop + CLI)**: Watches OpenCode Desktop (`drafts.sqlite`) and OpenCode CLI (`model.json`) every 2 seconds so switching models immediately recalculates context limits and remaining tokens.
- **3-Tab Menu Bar Popover**:
  - **OpenCode**: Session switcher (Auto / CLI Current / recent sessions), remaining & used context tokens, token breakdown (`In / Cache / Out / Reason`), **Cache Hit %** badge, 1-click **Copy `/compact`**, low-context warning notifications (< 15%), OpenCode Go & Console quota meters with `resetsAt` countdowns, today's per-model usage, and a **7-day activity bar chart**.
  - **Providers**: Live **OpenRouter** free daily request quota + UTC reset countdown & credit balance, **Google Gemini API** status & OpenCode daily usage, and **Ollama (Local)** server/model status.
  - **AI อื่นๆ**: Interactive **Antigravity 5-hour rolling reset tracker** (auto-estimates from local session activity or manual 5h / exact clock time picker + macOS notification on reset + model & remaining % notes), plus status & links for **Gemini CLI**, **Claude**, and **OpenCode**.
  - **Consoles ▾ Menu**: Quick dashboard links, widget style & opacity (`100% / 85% / 70%`), menu bar format, low-context alert toggle, native **Launch at Login** (`SMAppService`), and 1-click **Restart** (`⌘⇧R`).
- **Desktop Widget (4 Selectable Styles with boring.notch Animations)**:
  - **Dynamic Notch (`boring.notch` style)**: Seamless pitch-black MacBook notch island with curved top ears; automatically springs open on hover or click-to-lock, showing live context ring, quota/OpenRouter reset, Antigravity 5h timer, and bouncy quick actions (`Copy /compact`, `AG +5h`).
  - **Classic**, **Glass Ring**, and **Neon HUD**: Floating/Desktop cards with smooth spring hover lift, glowing border highlights, and tactile bouncy press buttons.
  - Draggable anywhere (position persisted), **Compact / Expanded** sizing, adjustable opacity, and **Desktop level** vs **Always on Top (Floating)** pinning.

## Requirements

- macOS 14.0+ (Sonoma or newer)
- Swift 6 / Xcode Command Line Tools (`xcode-select --install`)
- [OpenCode](https://opencode.ai) CLI / Desktop installed

## Install / Update

```sh
./install.sh
```

Builds a release binary, stops any running instance, installs `~/Applications/OCQuota.app`, and launches it immediately. Enable auto-start right inside the app via **`Consoles ▾ → เปิดอัตโนมัติตอนเปิดเครื่อง`**.

## Development & Tests

```sh
# Run standalone unit tests (no Xcode / XCTest required)
swift run OCQuotaTests

# Test against your live local OpenCode server
swift run OCQuotaTests -- --live

# Release build only
swift build -c release
```

## Uninstall

```sh
pkill -x OCQuota 2>/dev/null || true
rm -rf "$HOME/Applications/OCQuota.app"
```
