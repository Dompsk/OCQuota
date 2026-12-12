# Model Capabilities Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** แสดงความสามารถจริงของแต่ละโมเดล (รับรูป/PDF/เสียง/วิดีโอ, สร้างภาพ, tools, reasoning) ในคู่มือและในการ์ดโมเดลปัจจุบัน โดยดึงจาก `/api/model` จริงของเครื่องผู้ใช้

**Architecture:** เพิ่ม decode `capabilities`/`variants` ใน `ModelInfo` (optional ทั้งหมด) + `ModelCapabilityProfile` และ resolver ใน OCQuotaCore ให้ test ได้; `UsageSnapshot` แนบ profile ของโมเดลที่แสดง (default nil); ชั้น UI แปลง profile เป็นป้าย TH/EN ในคู่มือ (จับคู่ด้วย modelRef) และหน้าหลัก

**Tech Stack:** Swift 6, SwiftPM, SwiftUI/AppKit, macOS 14+

**Spec:** `docs/superpowers/specs/2026-12-13-model-capabilities-design.md`

## Global Constraints

- Field ใหม่ในโมเดลที่ decode ต้อง optional/default เพื่อไม่ให้ payload เก่าพัง
- `UsageSnapshot` field ใหม่ต้องมี default `nil` ใน init
- ป้ายข้อความแปล TH/EN ที่ชั้น view; core เก็บเฉพาะข้อมูลดิบ (ไม่ hardcode ภาษาใน profile)
- หลังจบงาน: `swift run OCQuotaTests` ผ่าน + `./install.sh`

## Review Focus

- โมเดลที่คู่มือมีแต่ `/api/model` ไม่มี (เช่น jev-1.13-free): ต้องไม่มีป้ายปลอมและไม่ crash
- โมเดลส่วนใหญ่สร้างภาพไม่ได้: ป้าย "สร้างภาพ" ต้องไม่ขึ้นมั่ว — ขึ้นเฉพาะ output มี image
- ชื่อเดียวกันคนละ provider (เช่น muse-ember-1.1-free อยู่ทั้ง opencode และ opencode-go): resolver ต้องจับคู่ provider ให้ถูกก่อน fallback ด้วย id

---

### Task 1: Core capability decoding + profile resolver

**Files:**
- Modify: `Sources/OCQuotaCore/Core.swift` (`ModelInfo`, `ModelCapabilityProfile`, `ContextMath.profile`)
- Test: `Sources/OCQuotaTests/main.swift`

**Interfaces:**
- Produces: `ModelCapabilities {tools: Bool?, input: [String]?, output: [String]?}` บน ModelInfo; `ModelInfo.variantIDs: [String]`; `ModelCapabilityProfile {inputModalities, outputModalities, supportsTools, reasoningVariantIDs, contextLimit}` + `supportsImageInput/ImageOutput/AudioInput/VideoInput/PDFInput/Reasoning`; `ContextMath.modelProfile(in:modelID:providerID:)`

- [ ] **Step 1: Write failing tests** — decode JSON ใกล้เคียงของจริง (kimi-k3: image+video in, tools, variants [max]; big-pickle: text only, no variants; image-output model) และ resolver เลือก provider ถูกตัว
- [ ] **Step 2: Run** `swift run OCQuotaTests` → FAIL (no member)
- [ ] **Step 3: Implement** decode + profile + resolver (exact provider+id ก่อน, fallback id อย่างเดียว)
- [ ] **Step 4: Run** → PASS

### Task 2: Snapshot carries current-model profile

**Files:**
- Modify: `Sources/OCQuotaCore/Snapshot.swift` (`UsageSnapshot.modelCapabilities`, builder เติมให้ main/CLI/Draft returns ที่มี models)
- Test: `Sources/OCQuotaTests/main.swift` (ผ่าน mock loader + builder ตรง)

**Interfaces:**
- Consumes: Task 1 `ContextMath.modelProfile`
- Produces: `UsageSnapshot.modelCapabilities: ModelCapabilityProfile?` (default nil)

- [ ] **Step 1: Write failing tests** — snapshot จาก loader mock ต้องมี profile image input ตามโมเดลนั้น
- [ ] **Step 2: Run** → FAIL (nil)
- [ ] **Step 3: Implement** เติมใน builder ทุก return path ที่มี models
- [ ] **Step 4: Run** → PASS; `swift run OCQuotaTests -- --live` ดู profile จริง

### Task 3: UI badges (guide + popover)

**Files:**
- Modify: `Sources/OCQuota/OpenCodeModelGuideView.swift` (badge row ต่อโมเดลในคู่มือ)
- Modify: `Sources/OCQuota/PopoverView.swift` (chips ใน context card)
- Modify: `Sources/OCQuota/UsageStore.swift` (เก็บ profiles ของทุกโมเดลจาก snapshot ล่าสุดไว้ให้คู่มือจับคู่ — snapshot มี models ทั้งก้อนอยู่แล้วใน loader แต่ไม่ได้เก็บ; เก็บ `[String: ModelCapabilityProfile]` keyed ด้วย "provider/id" และ id)

**Interfaces:**
- Consumes: Task 2 `snapshot.modelCapabilities`; guide `item.modelRef` แยกเป็น provider/id
- Produces: ป้าย 👁รูป 📄PDF 🎵เสียง 🎬วิดีโอ 🔧Tools 🧠Reasoning 🎨สร้างภาพ / สร้างภาพไม่ได้ (เฉพาะคู่มือ)

- [ ] **Step 1:** UsageStore เก็บ `modelProfilesByKey` จาก `loader` — หมายเหตุ: snapshot ไม่ได้พก ModelsResponse; เพิ่ม `profiles` ใน snapshot builder แทน (map key→profile ทุกโมเดลที่ decode ได้) เพื่อให้ UI ใช้ได้โดยไม่แก้ loader signature
- [ ] **Step 2:** วาด badge/pill helper ใช้ร่วม guide + popover (ไฟล์ใหม่ `CapabilityBadges.swift` ใน app target)
- [ ] **Step 3:** `swift build` + เทสต์เดิม + `./install.sh`

### Task 4: Verify + commit

- [ ] `swift build`, `swift run OCQuotaTests`, `--live` (ตรวจ tools/providers ไม่ regress)
- [ ] `./install.sh` + เปิดแอป
- [ ] Commit แยกชุด: core / snapshot+tests / ui (ตามไฟล์) — push เมื่อผู้ใช้สั่ง
