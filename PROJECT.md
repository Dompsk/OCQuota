# OCQuota — Project Overview

เอกสารสรุปโปรเจกต์ **OCQuota (v1.7)**: แอป macOS Menu Bar + Desktop Widget สำหรับติดตาม **โทเค็น context ที่เหลือใช้ได้, เวลารีเซ็ต (Reset), โควต้า Provider และเครื่องมือ AI ในเครื่อง**

## โครงสร้างโปรเจกต์

```
OCQuota/
├── Package.swift                       # SwiftPM package (Swift 6, macOS 14+)
├── README.md                           # คู่มือใช้งานทั่วไป
├── PROJECT.md                          # เอกสารสรุปสถาปัตยกรรม
├── install.sh                          # build release + ปิดตัวเดิม + ติดตั้ง ~/Applications/OCQuota.app + เปิดแอป
└── Sources/
    ├── OCQuota/
    │   ├── main.swift                  # SwiftUI MenuBarExtra (.window 3 แท็บ) + UsageStore + ตัวตรวจจับไฟล์ทุก 2 วิ
    │   └── WidgetWindow.swift          # Desktop Widget NSPanel 3 สไตล์ (Classic / Glass Ring / Neon HUD)
    ├── OCQuotaCore/
    │   ├── Core.swift                  # โครงสร้างข้อมูล token/โมเดล + ContextMath + คำนวณนับถอยหลัง reset
    │   ├── Snapshot.swift              # UsageSnapshot + SnapshotBuilder + QuotaFormatter + ProviderFormatter
    │   └── Loader.swift                # เรียก OpenCode API แบบขนาน + อ่าน Desktop drafts.sqlite & CLI model.json + OpenRouter/Ollama
    └── OCQuotaTests/
        └── main.swift                  # test harness แบบ standalone (ไม่ต้องใช้ Xcode/XCTest)
```

## แหล่งข้อมูลที่ใช้

1. **OpenCode Local API** (`opencode api get` แบบขนาน):
   - `/api/session/active`, `/api/session?limit=10`, `/api/session/{id}/context`, `/api/model`, `/api/info`
   - `/api/experimental/usage/limits` → OpenCode Go (`rolling`, `weekly`, `monthly`) & Console `budgets` พร้อม `resetsAt`
   - `/api/experimental/session/stats` → ยอดใช้งานวันนี้แยกตามโมเดล + นับถอยหลังรีเซ็ต 00:00
   - `/api/credential` → ตรวจสอบ API key ของ OpenRouter / Google ที่เชื่อมไว้ใน OpenCode
2. **OpenCode Desktop & CLI Live Model Sync**:
   - `~/Library/Application Support/ai.opencode.desktop/drafts.sqlite` (อ่านแบบ read-only รวม WAL) → โมเดล draft ล่าสุดของแต่ละ session และแท็บที่เปิดอยู่
   - `~/.local/state/opencode/model.json` → โมเดลล่าสุดที่เลือกใน OpenCode CLI
3. **Providers & Mac AI Tools**:
   - **OpenRouter**: `https://openrouter.ai/api/v1/key` และ `/api/v1/credits`
   - **Ollama**: `http://127.0.0.1:11434/api/tags` และ `/api/ps`
   - **Local Tools**: ตรวจจับ Gemini CLI, Claude, Antigravity และ OpenCode App

## คำสั่งที่ใช้บ่อย

```sh
# ติดตั้ง / อัปเดตแอป
./install.sh

# รันชุด unit tests
swift run OCQuotaTests

# ทดสอบกับข้อมูลจริงในเครื่อง
swift run OCQuotaTests -- --live
```
