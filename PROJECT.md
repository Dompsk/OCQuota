# OCQuota — Project Overview (v3.0)

เอกสารสรุปสถาปัตยกรรมโปรเจกต์ **OCQuota (v3.0)**: แอป macOS Menu Bar + Desktop Widget แบบ Native (Swift 6 / AppKit + SwiftUI) สำหรับติดตาม **โทเค็น Context, Cache Hit %, กราฟ 7 วัน, งบรายเดือน, เวลารีเซ็ต (Reset), โควต้า Multi-Provider และ AI Coding Tools บนเครื่อง**

## โครงสร้างโปรเจกต์

```text
OCQuota/
├── .github/workflows/ci.yml            # GitHub Actions CI (macOS build + OCQuotaTests)
├── Package.swift                       # SwiftPM package (Swift 6, macOS 14+)
├── README.md                           # คู่มือใช้งานและติดตั้งสำหรับ GitHub
├── PROJECT.md                          # เอกสารสรุปสถาปัตยกรรม
├── install.sh                          # build release + ติดตั้ง ~/Applications/OCQuota.app + เปิดแอป
└── Sources/
    ├── OCQuota/
    │   ├── main.swift                  # Pure AppKit @main + AppDelegate
    │   ├── UsageStore.swift            # State, SSE watcher, file watcher, Budget Alert, CSV/JSON Export
    │   ├── Localization.swift          # ระบบสลับภาษา ไทย / English (TH / EN)
    │   ├── MenuBarController.swift     # Status item hover tracking + boring.notch 2-stage liquid unfurl
    │   ├── PopoverView.swift           # 3-tab Obsidian Black Glass / Frosted Glass UI + Compact mode
    │   ├── SettingsView.swift          # หน้าตั้งค่าครบวงจร (ภาษา, ธีม, วิดเจ็ต, งบรายเดือน, Export)
    │   └── WidgetWindow.swift          # Desktop Widget 4 สไตล์ (Dynamic Island / Classic / Glass / Neon)
    ├── OCQuotaCore/
    │   ├── Core.swift                  # โครงสร้าง token/โมเดล + ContextMath (Cache Hit %, Reset countdown)
    │   ├── Snapshot.swift              # UsageSnapshot, ProviderFormatter, QuotaFormatter, AntigravityTracker
    │   ├── Loader.swift                # Direct Local HTTP + ModelCatalogCache (5m TTL) + LocalOpenCodeStateReader
    │   ├── EventStream.swift           # OpenCode SSE (/api/event) real-time subscriber พร้อม debounce & backoff
    │   ├── LocalAgentScanner.swift     # Read-only JSONL scanner สำหรับ Claude Code & Codex CLI
    │   └── Analytics.swift             # Monthly BudgetEvaluator & UsageReportExporter (CSV / JSON)
    └── OCQuotaTests/
        └── main.swift                  # Standalone test suite (ไม่ต้องใช้ Xcode / XCTest)
```

## การเชื่อมต่อข้อมูล

1. **OpenCode Direct Local HTTP + SSE Realtime + Model Cache**:
   - เชื่อมต่อ `~/.local/state/opencode/service.json` (HTTP Basic Auth) แบบตรง (~1–18ms) พร้อม fallback `opencode api get`
   - Subscribe SSE `/api/event` เพื่ออัปเดตทันทีเมื่อ AI ตอบจบ (debounce 650ms) และแคช `/api/model` (~300KB) ไว้ในแรม 5 นาที
   - ดึง `/api/experimental/session/stats` สำหรับวันนี้, 7 วัน และรายเดือน (สำหรับ Spend Budget Alert & Export)
2. **Live Model Sync (Desktop + CLI + Draft Tabs)**:
   - อ่าน `drafts.sqlite` (read-only รวม WAL, `tabs.recent`, `:session:<id>:prompt`, `opencode.draft.*`) และ `~/.local/state/opencode/model.json`
3. **Providers & Local AI Tools**:
   - **Cloud Providers**: OpenRouter (`/api/v1/key`, `/api/v1/credits`), Google Gemini API, DeepSeek (`/user/balance`), OpenAI, Anthropic, Groq
   - **Local Servers**: Ollama (`127.0.0.1:11434`), LM Studio (`127.0.0.1:1234`)
   - **AI Tools**: Antigravity (5h rolling window tracker), Claude Code (`~/.claude/projects`), Codex CLI (`~/.codex/sessions`), Gemini CLI, Claude.app, OpenCode

## คำสั่งที่ใช้บ่อย

```sh
./install.sh
swift run OCQuotaTests
swift run OCQuotaTests -- --live
```
