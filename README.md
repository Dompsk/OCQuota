# OCQuota

Native macOS menu bar app & Desktop Widget for monitoring **OpenCode** context tokens, reset timers, multi-provider quotas (**OpenRouter**, **Google Gemini**, **Ollama**), and local AI tools on macOS.

## Features

- **Menu Bar Live Counter**: Displays remaining context tokens and percentage (e.g., `OC 956k · 91%`) at a glance. Automatically tracks the active session, currently open OpenCode Desktop tab, or OpenCode CLI model.
- **Instant Model Sync (Desktop + CLI)**: Watches OpenCode Desktop (`drafts.sqlite`) and OpenCode CLI (`model.json`) every 2 seconds so switching models immediately recalculates context limits and remaining tokens without needing to send a prompt first.
- **3-Tab Menu Bar Popover**:
  - **OpenCode**: Session switcher (Auto / CLI Current / recent sessions), remaining & used context tokens, token breakdown (`In / Cache / Out / Reason`), OpenCode Go & Console quota meters with `resetsAt` countdowns, and today's usage per model with midnight reset countdown.
  - **Providers**: Live **OpenRouter** free daily request quota + UTC reset countdown & credit balance, **Google Gemini API** status & OpenCode daily usage, and **Ollama (Local)** server/model status.
  - **AI อื่นๆ**: Interactive **Antigravity 5-hour rolling reset tracker** (auto-estimates from local session activity or manual 5h / clock time picker + macOS reset notification + model & remaining % notes), plus status & quick links for **Gemini CLI**, **Claude**, and **OpenCode**.
  - **Consoles ▾ & Restart**: Quick links to OpenCode Console, OpenRouter Credits, Google AI Studio Usage, Claude Usage, Gemini Web, widget theme controls, and 1-click **Restart** (`⌘⇧R`).
- **Desktop Widget (3 Selectable Styles)**:
  - **Classic**: Minimal translucent frosted-glass card with horizontal progress bar.
  - **Glass Ring**: Apple Glass / visionOS style with glowing circular progress ring and dual glass metric tiles.
  - **Neon HUD**: Dark monospaced developer telemetry card with 22-segment LED gauge bar.
  - Supports dragging anywhere (position persisted), **Compact / Expanded** sizing, and **Desktop level** vs **Always on Top (Floating)** pinning.

## Requirements

- macOS 14.0+ (Sonoma or newer)
- Swift 6 / Xcode Command Line Tools (`xcode-select --install`)
- [OpenCode](https://opencode.ai) CLI / Desktop installed (`opencode` in PATH)

## Install / Update

```sh
./install.sh
```

Builds a release binary, stops any running instance, installs `~/Applications/OCQuota.app`, and launches it immediately.

To start automatically at login:
**System Settings → General → Login Items & Extensions → Open at Login** → add `OCQuota.app`.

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
