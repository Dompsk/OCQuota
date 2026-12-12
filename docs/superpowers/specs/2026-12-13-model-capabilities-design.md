# Model Capabilities Design (2026-12-13)

## Intent
ผู้ใช้ต้องการรู้ว่าแต่ละโมเดล "เหมาะกับงานแบบไหน ทำอะไรได้บ้าง ใช้รูปได้ไหม สร้างภาพได้ไหม" โดยไม่ต้องเดาจากชื่อโมเดล

## Evidence (2026-12-13, เครื่องนี้)
- OpenCode `/api/model` ส่ง 436 โมเดล พร้อม `capabilities {tools, input[], output[], temperature}`, `variants[]` (ระดับ reasoning), `cost`, `family`, `limit`
- สถิติจริง: input image 302, pdf 147, video 128, audio 65; output image มีแค่ 3 โมเดล, audio 2; tools 389; variants 313
- แอปเดิม decode แค่ `id/name/providerID/limit` ทิ้งข้อมูลนี้ไป; คู่มือ 42 โมเดลมี strengths/best เป็นข้อความไทยล้วน ไม่มีป้ายโครงสร้าง

## Approaches
- **A (เลือก):** ดึงความสามารถจริงจากเซิร์ฟเวอร์ — เพิ่ม decode + `ModelCapabilityProfile` ใน core, แสดงป้ายสั้น ๆ ในคู่มือและในการ์ดโมเดลปัจจุบัน. แม่นยำ อัปเดตเอง ไม่ต้องเขียนข้อมูล 42 โมเดลมือ. ข้อเสีย: โมเดลที่คู่มือมีแต่เซิร์ฟเวอร์ไม่มี (เช่น jev-1.1-free) จะไม่มีป้าย — ใช้วิธีซ่อนเงียบ ๆ ไม่เดา
- B: ข้อมูล static ใน guide data ทั้ง 42 ตัว — คุมคำอธิบายได้ แต่ดูแลยาก เสี่ยงผิด และไม่ครอบคลุม 436 โมเดล
- C: ผสม A+B — งานเยอะสุด ไม่คุ้มรอบนี้

## Design (Approach A)
- Core: `ModelInfo` เพิ่ม `capabilities` (tools/input/output, optional ทั้งหมดเพื่อ backward compat) และ `variants` ids; ตัวช่วย `ContextMath.modelProfile(in:modelID:providerID:)` คืน `ModelCapabilityProfile` (modalities, supportsTools, reasoningVariantIDs, contextLimit)
- Snapshot: `UsageSnapshot.modelCapabilities: ModelCapabilityProfile?` (default nil) เติมจาก builder สำหรับโมเดลที่เลือก/CLI/Draft
- Guide: จับคู่ guide item กับโมเดลจริงด้วย modelRef (`provider/id` → providerID + id) แสดงป้ายในทุกแถว: รูป/PDF/เสียง/วิดีโอ/Tools/Reasoning/สร้างภาพ (ป้ายสร้างภาพแสดงเฉพาะเมื่อ output มี image; ถ้า profile มีแต่ไม่มี image ให้แสดงป้ายจาง "สร้างภาพ: ไม่ได้" เพื่อตอบคำถามตรง ๆ)
- Popover หน้าหลัก: ป้ายเดียวกันบรรทัดใต้ชื่อโมเดลปัจจุบัน (เฉพาะค่าบวกที่รองรับ เพื่อไม่ให้รก)
- ข้อความ "เหมาะกับงาน" ใช้ strengths/best เดิมในคู่มือ; ป้ายเป็นข้อมูลดิบ ข้อความป้ายแปล TH/EN ที่ชั้น view ตามเดิม
- Tests: decode JSON ตัวอย่างใกล้เคียงของจริง, resolver จับคู่ provider ถูกตัว, builder แนบ profile, image-output detection

## Non-goals
- ไม่แสดงราคา (cost) รอบนี้, ไม่แก้ข้อความ strengths/best ของคู่มือ, ไม่เพิ่มโมเดลในคู่มือ
