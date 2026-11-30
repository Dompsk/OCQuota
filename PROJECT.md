# OCQuota — Project Overview (v2.0)

เอกสารสรุปโปรเจกต์ **OCQuota (v2.0)**: แอป macOS Menu Bar + Desktop Widget สำหรับติดตาม **โทเค็น context, Cache Hit %, กราฟ 7 วัน, เวลารีเซ็ต (Reset), โควต้า Provider และ Antigravity Tracker**

## โครงสร้างโปรเจกต์

```
OCQuota/
├── Package.swift                       # SwiftPM package (Swift 6, macOS 14+)
├── README.md                           # คู่มือใช้งานทั่วไป
├── PROJECT.md                          # เอกสารสรุปสถาปัตยกรรม
├── install.sh                          # build release + ปิดตัวเดิม + ติดตั้ง ~/Applications/OCQuota.app + เปิดแอป
└── Sources/
    ├── OCQuota/
    │   ├── main.swift                  # SwiftUI MenuBarExtra (3 แท็บ + 7-day chart + SMAppService + แจ้งเตือน)
    │   └── WidgetWindow.swift          # Desktop Widget NSPanel 3 สไตล์ (Classic / Glass Ring / Neon HUD) + Opacity
    ├── OCQuotaCore/
    │   ├── Core.swift                  # โครงสร้าง token/โมเดล + ContextMath (Cache Hit %, Reset countdown)
    │   ├── Snapshot.swift              # UsageSnapshot + AntigravityTracker + Weekly Activity + Formatters
    │   └── Loader.swift                # Direct Local HTTP (service.json) + fallback CLI + Desktop/CLI live model sync
    └── OCQuotaTests/
        └── main.swift                  # test harness แบบ standalone (ไม่ต้องใช้ Xcode/XCTest)
```

## การเชื่อมต่อข้อมูล

1. **OpenCode Direct Local HTTP** (`~/.local/state/opencode/service.json`, fallback `opencode api get`):
   - ดึง `/api/session/active`, `/api/session?limit=10`, `/api/session/{id}/context`, `/api/model`, `/api/info`, `/api/credential`, `/api/experimental/usage/limits`, `/api/experimental/session/stats` (วันนี้ + 7 วัน) แบบขนานใน ~20–50ms
2. **Live Model Sync (Desktop + CLI)**:
   - อ่าน `drafts.sqlite` (read-only รวม WAL) และ `~/.local/state/opencode/model.json` พร้อมตรวจจับการเปลี่ยนแปลงทุก 2 วินาที
3. **Providers & Antigravity**:
   - **OpenRouter**: `/api/v1/key` + `/api/v1/credits`
   - **Ollama**: `http://127.0.0.1:11434/api/tags` + `/api/ps`
   - **Antigravity**: ประมาณรอบ 5 ชม. จาก `~/.gemini/antigravity/brain` หรือตั้งเวลารีเซ็ตเอง + แจ้งเตือน macOS Notification

## คำสั่งที่ใช้บ่อย

```sh
./install.sh
swift run OCQuotaTests
swift run OCQuotaTests -- --live
```
