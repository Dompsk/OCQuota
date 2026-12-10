# OCQuota — Project Overview (v3.4.0)

เอกสารสรุปสถาปัตยกรรมโปรเจกต์ **OCQuota (v3.4.0)**: แอป macOS Menu Bar แบบ Native (Swift 6 / AppKit + SwiftUI) สำหรับติดตาม **โทเค็น Context, Burn Rate, Cache Hit %, กราฟ 7 วัน, งบรายเดือน, เวลารีเซ็ต (Reset), โควต้า Multi-Provider, AI Coding Tools และคู่มือเปรียบเทียบโมเดล Antigravity**

## โครงสร้างโปรเจกต์

```text
OCQuota/
├── .github/workflows/
│   ├── ci.yml                          # GitHub Actions CI (macOS build + OCQuotaTests)
│   └── release.yml                     # Auto-build & publish OCQuota-<tag>-macos.zip on v* tags
├── Package.swift                       # SwiftPM package (Swift 6, macOS 14+)
├── README.md                           # คู่มือใช้งานและติดตั้งสำหรับ GitHub
├── PROJECT.md                          # เอกสารสรุปสถาปัตยกรรม
├── install.sh                          # build release + ฝัง AppIcon.icns + ติดตั้ง ~/Applications/OCQuota.app
├── Resources/AppIcon.icns              # ไอคอนแอปโทน Obsidian Black Glass
├── scripts/generate_icon.swift         # สคริปต์สร้าง AppIcon.icns ด้วย CoreGraphics
└── Sources/
    ├── OCQuota/
    │   ├── main.swift                  # Pure AppKit @main + AppDelegate
    │   ├── UsageStore.swift            # State, SSE watcher, file watcher, Budget Alert, CSV/JSON Export, Updates
    │   ├── Localization.swift          # ระบบสลับภาษา ไทย / English (TH / EN)
    │   ├── GlassComponents.swift       # Shared glass backdrop, bouncy buttons & hover tracking
    │   ├── GlobalHotkeyManager.swift   # คีย์ลัดเรียกเปิดจากทุกแอป (⌥⇧O)
    │   ├── MenuBarController.swift     # Status item mini ring + hover tracking + boring.notch 2-stage liquid unfurl
    │   ├── PopoverView.swift           # 3-tab Obsidian Black Glass / Frosted Glass UI + Compact mode + AG drawer
    │   ├── AntigravityGuideView.swift  # คู่มือเปรียบเทียบโมเดล Antigravity & แนวทางใช้โควต้า
    │   ├── OpenCodeModelGuideView.swift # คู่มือโมเดล OpenCode Go & โมเดลฟรี (แท็บ, คลิกดูความถนัด, คัดลอก Model ID)
    │   ├── OpenCodeModelGuideData.swift # ข้อมูลโมเดล OpenCode Go (31) และโมเดลฟรี (11)
    │   └── SettingsView.swift          # หน้าตั้งค่าครบวงจร (ภาษา, ธีม, คีย์ลัด, งบรายเดือน, Export, อัปเดต)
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
