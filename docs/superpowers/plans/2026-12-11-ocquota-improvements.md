# OCQuota P0/P1/P2 Improvements Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** ปิดช่องว่าง P0 (UI ที่หายไป, i18n ไม่ครบ, แจ้งเตือนเปราะบาง, Settings แข็ง, Export เก่า), ปรับระบบ P1 (โหลดซ้ำ, polling, live timer, forecast, history 30 วัน, accessibility) และเพิ่มฟีเจอร์ P2 (diagnostics, menu-bar source, cache savings) โดยไม่ทำของเดิมพัง

**Architecture:** แก้แบบเพิ่มทีละชุดที่ build/test/ติดตั้งได้ด้วยตัวเอง: (1) คืน UI External Tools + Antigravity ที่โค้ดมีอยู่แล้วแต่ไม่มีปุ่ม, (2) ส่ง `DisplayLanguage` ให้ทุกจุดที่ยัง hardcode ไทย, (3) เปลี่ยน notification เป็น UNUserNotificationCenter พร้อม fallback osascript, (4) เพิ่ม cache ใน UsageLoader + history store แบบไฟล์ JSON ใน App Support, (5) เพิ่ม forecast/diagnostics/accessibility โดยไม่เปลี่ยนโครงสร้าง snapshot เดิม (เพิ่ม field แบบ default nil/0 เท่านั้น)

**Tech Stack:** Swift 6, SwiftPM, AppKit + SwiftUI, SQLite3 (อ่านอย่างเดียว), UserNotifications, macOS 14+

**Spec:** ข้อเสนอแนะในแชท 2026-12-11 (P0 ข้อ 1–6, P1 ข้อ 7–13, P2 ตารางฟีเจอร์)

## Global Constraints

- macOS 14.0+, Swift 6 — ห้ามเพิ่ม dependency ภายนอก
- ฟังก์ชันใน OCQuotaCore ที่แก้ข้อความต้องมี default `language: DisplayLanguage = .th` เพื่อไม่ให้ test เดิมพัง
- Field ใหม่ใน struct ที่ decode/print ต้องมี default value (backward compatible)
- หลังจบทุก Task: `swift run OCQuotaTests` ต้อง ALL TESTS PASSED และรัน `./install.sh` + เปิดแอป
- ห้ามลบ CSV column เดิม / JSON field เดิมใน export (เพิ่มได้อย่างเดียว)

## Review Focus

- โหมด EN: ข้อความ context detail, session choices, tools, quota meters ต้องไม่หลุดภาษาไทย
- Notification permission ถูกปฏิเสธ/ยังไม่ถาม: แอปต้องไม่ค้างและยังแสดง badge ใน UI ได้
- ไฟล์ history เสียหาย/เขียนทับซ้อน: ต้องเริ่มใหม่เงียบ ๆ ไม่ crash และไม่ทำ refresh ช้าลง
- Loader cache ค้าง: forceModels (⌘R / ปุ่ม Refresh) ต้องทะลุ cache เสมอ
- AG reset due + provider alert รายวัน: ต้องไม่แจ้งซ้ำในวันเดียวกัน

---

### Task 1 (P0-1 + P0-2): คืน UI External Tools และ Antigravity

**Files:**
- Modify: `Sources/OCQuota/PopoverView.swift` (providersTabContent เพิ่ม section tools; compact เพิ่มบล็อก AG แบบ toggle)
- Modify: `Sources/OCQuota/SettingsView.swift` (เพิ่ม Section 3: Antigravity + เครื่องมือในเครื่อง)
- Modify: `Sources/OCQuota/UsageStore.swift:506-508` (`toggleCompactAGDetail` ใช้จริงแล้ว)
- Test: `Sources/OCQuotaTests/main.swift` (เช็ค snapshot.externalTools ยังถูกส่งถึง UI state)

**Interfaces:**
- Consumes: `UsageSnapshot.externalTools: [ExternalToolDisplay]`, `store.agStatus`, `store.agQuotaEstimate`, `store.startAntigravity5hWindow()`, `store.applyAntigravityPickerTime()`, `store.resetAntigravityToAuto()`, `store.setAntigravityManualPercent(_:)`, `store.setAntigravityQuotaReferenceTurns(_:)`
- Produces: ปุ่ม/การ์ดที่เรียกฟังก์ชันข้างต้นจริง

- [ ] เพิ่มการ์ด External Tools ใน `providersTabContent` ต่อจาก providers (ชื่อ, badge, detail, ปุ่มเปิด dashboard ถ้ามี)
- [ ] เพิ่ม section ใน compact view: แสดง AG% + ปุ่มขยายรายละเอียด (`toggleCompactAGDetail`) ที่มีปุ่มเริ่มรอบ 5 ชม./ตั้งเวลา/คืนค่าอัตโนมัติ/ตั้ง % เอง/reference turns
- [ ] เพิ่ม Settings Section 3 "Antigravity & เครื่องมือ" (toggle แจ้งเตือน AG, ลิงก์เปิดแอป AG)
- [ ] `swift build` + `swift run OCQuotaTests` + `./install.sh`

### Task 2 (P0-3): i18n ให้ครบทุกจุด

**Files:**
- Modify: `Sources/OCQuotaCore/Snapshot.swift` (`SessionStatus.label(for:)`, `AntigravityResetSource.label(for:)`, detail/sessionName ใน `SnapshotBuilder.make`, weekday ใน `makeWeeklyActivityPoints`, ข้อความ Ollama, `QuotaFormatter` ส่ง language)
- Modify: `Sources/OCQuotaCore/Loader.swift` (`LocalToolInspector.scan(openCodeVersion:language:)`, `UsageLoader` ส่ง language ให้ toolScanner ผ่าน throttled wrapper, `cliSubprocess` ข้อความ error ตามภาษาไม่ได้ถือเป็น UI หลัก — คงเดิม)
- Modify: `Sources/OCQuota/UsageStore.swift` (throttled scanner ส่ง language ปัจจุบัน)
- Test: `Sources/OCQuotaTests/main.swift` (snapshot โหมด `.en` ต้องไม่มีคำไทยใน detail/sessionName/weekday labels)

**Interfaces:**
- Consumes: `DisplayLanguage`, `UsageLoader.load(..., language:)`
- Produces: `SessionStatus.label(for: DisplayLanguage)`, `AntigravityResetSource.label(for:)`, `makeWeeklyActivityPoints(..., language:)`

- [ ] เขียน test โหมด EN ก่อน แล้วแก้ให้ผ่าน
- [ ] แทนที่ hardcode ไทยทุกจุดข้างต้น (คง default `.th` ใน signature เดิมเพื่อ backward compat)
- [ ] `swift run OCQuotaTests` + `./install.sh`

### Task 3 (P0-4): แจ้งเตือนด้วย UNUserNotificationCenter

**Files:**
- Create: `Sources/OCQuota/NotificationManager.swift` (ขอ permission, ส่ง banner, fallback osascript เมื่อ denied/undeclared)
- Modify: `Sources/OCQuota/UsageStore.swift` (`sendMacNotification` เรียก manager, อัปเดตข้อความ Test Alert ให้รวม Provider)
- Test: build + ทดสอบปุ่ม Test Alert ด้วยตา

**Interfaces:**
- Produces: `NotificationManager.shared.requestAuthorizationIfNeeded()`, `post(title:body:identifier:)`

- [ ] สร้าง manager (category `OCQUOTA_OPEN` คลิกเปิดแอป), ขอ permission ครั้งแรกเมื่อเปิด toggle แจ้งเตือนใด ๆ
- [ ] UsageStore เปลี่ยนทุกจุดเรียกใช้ manager, เก็บ osascript เป็น fallback เมื่อ permission denied
- [ ] `swift build` + `./install.sh` + ทดสอบ Test Alert

### Task 4 (P0-5 + P1-10): Export เป็นโครงสร้าง + คาดการณ์งบสิ้นเดือน

**Files:**
- Modify: `Sources/OCQuotaCore/Analytics.swift` (version จาก parameter ไม่ hardcode, `ProviderEntry` เพิ่ม `remainingPercent/resetText`, เพิ่ม `quotaMeters` + `externalTools`, `BudgetEvaluator.forecast(...)`)
- Modify: `Sources/OCQuota/UsageStore.swift` (ส่ง `Self.appVersion`, แนบ forecast ใน budgetStatus)
- Modify: `Sources/OCQuota/PopoverView.swift` (แสดงบรรทัด forecast ใน dailySection เมื่อตั้งงบ)
- Test: `Sources/OCQuotaTests/main.swift` (forecast คำนวณถูก, JSON มี field ใหม่, CSV เก่าไม่หาย)

**Interfaces:**
- Produces: `BudgetStatus.projectedMonthEndUSD: Double?`, `BudgetEvaluator.forecast(spentUSD:limitUSD:dayOfMonth:daysInMonth:) -> Double?`, `UsageReportExporter.makeJSON(from:appVersion:)`

- [ ] เขียน test forecast/export ก่อน แล้วแก้ให้ผ่าน
- [ ] อัปเดต exporter + UI
- [ ] `swift run OCQuotaTests` + `./install.sh`

### Task 5 (P0-6 + P2 toggles): Settings อิสระ + แยกประเภทแจ้งเตือน

**Files:**
- Modify: `Sources/OCQuota/SettingsView.swift` (กรอกงบเองเป็น TextField, threshold/refresh เป็นแบบกำหนดค่าได้, toggle แยก: Context / Provider Quota / Budget / AG, toggle สแกนเครื่องมือและ AG)
- Modify: `Sources/OCQuota/UsageStore.swift` (UserDefaults keys ใหม่ + ค่า default เดิม, `checkProviderQuotaAlerts` ใช้ toggle/threshold ของตัวเอง, loader ข้าม scan เมื่อปิด)
- Test: build + ตรวจค่า default หลังอัปเกรด (ของเดิมต้องคงอยู่)

**Interfaces:**
- Produces: `notifyProviderQuota: Bool`, `providerQuotaThresholdPercent: Int`, `scanExternalTools: Bool`, `scanAntigravity: Bool`

- [ ] เพิ่ม state + keys โดย migrate ค่าเก่า (threshold/provider ใช้ค่าเดิมเป็น default)
- [ ] อัปเกรด UI Settings (Stepper/TextField แทน picker ตายตัวบางจุด)
- [ ] `swift build` + `./install.sh`

### Task 6 (P1-7 + P1-13): Loader cache + subprocess ปลอดภัย

**Files:**
- Modify: `Sources/OCQuotaCore/Loader.swift` (`TTLCache` ทั่วไปแทน ModelCatalogCache เดี่ยว: credential/info/quota/stats key ตามช่วงเวลา, `cliSubprocess` อ่านสอง pipe พร้อมกัน + timeout 10 วิ, ตัด daily ออกจาก weekly เมื่อทำได้)
- Test: `Sources/OCQuotaTests/main.swift` (mock loader นับจำนวนครั้งที่เรียก stats ต้องไม่เพิ่มเมื่อ cache ยังไม่หมดอายุ, forceModels ข้าม cache)

**Interfaces:**
- Produces: `UsageLoader` behavior เดิมทุกอย่างจากภายนอก (signature `load` ไม่เปลี่ยน)

- [ ] เขียน test cache behavior ก่อน
- [ ] ใส่ cache + แก้ subprocess (DispatchQueue อ่าน stdout/stderr ขนานกัน + kill หลัง timeout)
- [ ] `swift run OCQuotaTests -- --live` เทียบเวลา tools/providers + `./install.sh`

### Task 7 (P1-8 + P1-9): Polling/SSE ฉลาดขึ้น + Live timer ผูก session

**Files:**
- Modify: `Sources/OCQuotaCore/EventStream.swift` (parse `sessionID` จาก payload ทั้ง busy/idle และ relevant event)
- Modify: `Sources/OCQuota/UsageStore.swift` (กรอง busy/idle เฉพาะ session ที่เลือก/Auto active, tok/s คำนวณเฉพาะเมื่อ session เดิม, หยุด fingerprint refresh ถี่เมื่อ SSE live แต่ยังเช็ค model switch แบบเบา)
- Test: `Sources/OCQuotaTests/main.swift` (parse session.idle พร้อม id)

**Interfaces:**
- Produces: `OpenCodeEventWatcher.parseActivityBusyState(...)` คงเดิม + เพิ่ม `parseActivityEvent(fromLine:) -> (sessionID: String?, isBusy: Bool)?`

- [ ] เขียน test parse ก่อน
- [ ] แก้ watcher + UsageStore
- [ ] `swift run OCQuotaTests` + `./install.sh`

### Task 8 (P1-11): ประวัติ 30 วันแบบ persist

**Files:**
- Create: `Sources/OCQuotaCore/History.swift` (`UsageHistoryEntry`, `UsageHistoryStore` โหลด/บันทึก JSON ที่ App Support, รวมรายการวันเดียวกัน, prune > 90 วัน)
- Modify: `Sources/OCQuota/UsageStore.swift` (บันทึก daily rollup ทุก refresh แบบ throttle ครั้งเดียวต่อวัน, seed 7 วันแรกจาก weeklyActivity)
- Modify: `Sources/OCQuota/PopoverView.swift` (กราฟ 30 วันใต้ daily section, แสดงเฉพาะเมื่อมีข้อมูล ≥ 2 วัน)
- Test: `Sources/OCQuotaTests/main.swift` (บันทึก/อ่านไฟล์ชั่วคราว, prune, รวมวันเดียวกัน)

**Interfaces:**
- Produces: `UsageHistoryStore.record(_:at:)`, `UsageHistoryStore.entries(limit:)`, `UsageSnapshot` ไม่เปลี่ยน

- [ ] เขียน test store ก่อน
- [ ] ใส่ store + UI กราฟ 30 วัน
- [ ] `swift run OCQuotaTests` + `./install.sh`

### Task 9 (P1-12 + P2): Accessibility, คีย์ลัดแท็บ, Diagnostics, Menu ring source, Cache savings

**Files:**
- Modify: `Sources/OCQuota/PopoverView.swift` (⌘1/⌘2 สลับแท็บ, `accessibilityLabel` ปุ่มไอคอน, แถว Cache savings, session search เมื่อมี > 10 รายการ)
- Modify: `Sources/OCQuota/MenuBarController.swift` + `Localization.swift` (`MenuBarDisplayMode` เพิ่มโหมด AG% / Provider%)
- Modify: `Sources/OCQuota/SettingsView.swift` (การ์ด Diagnostics: SSE, เวอร์ชัน OpenCode, error ล่าสุด, ปุ่ม Copy)
- Modify: `Sources/OCQuotaCore/*` (ข้อความ diagnostics ใช้ข้อมูลที่มีอยู่แล้วใน snapshot/store)
- Test: build + tests เดิมต้องผ่าน

- [ ] เพิ่ม accessibility + shortcuts
- [ ] เพิ่มโหมด menu bar ใหม่ (ค่าที่บันทึกเก่าต้องยังอ่านได้)
- [ ] เพิ่ม Diagnostics + cache savings
- [ ] `swift run OCQuotaTests` + `./install.sh`

---
ทุก Task จบด้วยการรัน `./install.sh` และเปิดแอปก่อนเริ่ม Task ถัดไป
