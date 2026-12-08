import Foundation

struct OpenCodeQuota {
  let five: Int
  let week: Int
  let month: Int
  let usd: Int?
}

struct OpenCodeModelGuideItem: Identifiable {
  enum Group {
    case go
    case free
  }

  let id: String
  let name: String
  let modelRef: String
  let group: Group
  let context: String
  let quota: OpenCodeQuota?
  let strengths: [String]
  let best: String
  let privacy: String

  static let allModels: [OpenCodeModelGuideItem] = [
    OpenCodeModelGuideItem(
      id: "kimi-k3",
      name: "Kimi K3",
      modelRef: "opencode-go/kimi-k3",
      group: .go,
      context: "1,048,576",
      quota: OpenCodeQuota(five: 98, week: 245, month: 490, usd: 15),
      strengths: ["งาน agent ที่ทำต่อเนื่องนาน ๆ", "อ่านเอกสาร/โค้ดขนาดใหญ่ (1M token)", "งานที่มีภาพและวิดีโอประกอบ"],
      best: "โปรเจกต์ใหญ่ที่ต้องอ่านโค้ดทั้งระบบ หรือวิเคราะห์เอกสารยาว ๆ พร้อมภาพประกอบ",
      privacy: "ฝึกโมเดลจากข้อมูล: ไม่ · Zero retention: ใช่"
    ),
    OpenCodeModelGuideItem(
      id: "gemini-4-argon",
      name: "Gemini 4 Argon",
      modelRef: "opencode-go/gemini-4-argon",
      group: .go,
      context: "1,048,576",
      quota: OpenCodeQuota(five: 142, week: 355, month: 710, usd: 15),
      strengths: ["วิศวกรรมซอฟต์แวร์ที่ซับซ้อน", "คณิตศาสตร์และวิทยาศาสตร์เชิงลึก", "agent อัตโนมัติระยะยาว", "รับ input ได้หลายแบบ (ภาพ เสียง วิดีโอ PDF)"],
      best: "งานวางแผนสถาปัตยกรรม หรือโจทย์เชิงตรรกะที่ยาก",
      privacy: "ฝึกโมเดลจากข้อมูล: ไม่ · Zero retention: ไม่"
    ),
    OpenCodeModelGuideItem(
      id: "qwen3.8-max",
      name: "Qwen3.8 Max",
      modelRef: "opencode-go/qwen3.8-max",
      group: .go,
      context: "1,000,000",
      quota: OpenCodeQuota(five: 162, week: 405, month: 810, usd: 15),
      strengths: ["เขียนโค้ดและงานอาชีพ", "งาน agent หลายขั้นตอน", "รับภาพ วิดีโอ เป็น input"],
      best: "งานเขียนโค้ดหลายไฟล์ที่ต้องการความแม่นยำและมีขั้นตอนหลายชั้น",
      privacy: "ฝึกโมเดลจากข้อมูล: ไม่ · Zero retention: ใช่"
    ),
    OpenCodeModelGuideItem(
      id: "grok-4.7",
      name: "Grok 4.7",
      modelRef: "opencode-go/grok-4.7",
      group: .go,
      context: "500,000",
      quota: OpenCodeQuota(five: 169, week: 422, month: 845, usd: 15),
      strengths: ["agent ที่รันยาว", "เขียนโค้ดและงานความรู้", "งานที่เกี่ยวกับภาพ"],
      best: "งาน agent ยาว ๆ และงานวิเคราะห์ความรู้ทั่วไป",
      privacy: "ฝึกโมเดลจากข้อมูล: ไม่ · Zero retention: ไม่"
    ),
    OpenCodeModelGuideItem(
      id: "glm-5.4",
      name: "GLM-5.4",
      modelRef: "opencode-go/glm-5.4",
      group: .go,
      context: "1,000,000",
      quota: OpenCodeQuota(five: 198, week: 495, month: 990, usd: 15),
      strengths: ["เขียนโค้ดและส่งมอบโปรเจกต์ทั้งก้อน", "agent", "รับภาพและ PDF เป็น input"],
      best: "ทำงานพัฒนาทั้งโปรเจกต์ตั้งแต่ต้นจนจบ",
      privacy: "ฝึกโมเดลจากข้อมูล: ไม่ · Zero retention: ใช่"
    ),
    OpenCodeModelGuideItem(
      id: "step-5",
      name: "Step 5",
      modelRef: "opencode-go/step-5",
      group: .go,
      context: "1,000,000",
      quota: OpenCodeQuota(five: 426, week: 1065, month: 2130, usd: 15),
      strengths: ["เขียนโค้ดและงานอาชีพ", "รับวิดีโอเป็น input", "context 1M token"],
      best: "งานที่ผสมโค้ดกับเอกสารและวิดีโอ",
      privacy: "ฝึกโมเดลจากข้อมูล: ไม่ · Zero retention: ใช่"
    ),
    OpenCodeModelGuideItem(
      id: "qwen4-max",
      name: "Qwen4 Max",
      modelRef: "opencode-go/qwen4-max",
      group: .go,
      context: "1,000,000",
      quota: OpenCodeQuota(five: 463, week: 1158, month: 2315, usd: 15),
      strengths: ["เขียนโค้ด", "ออกแบบหน้าเว็บ frontend", "งานสำนักงานและเอกสาร", "agent ที่ซับซ้อน"],
      best: "งานหน้าเว็บ UI และงาน office ที่ต้องใช้ agent",
      privacy: "ฝึกโมเดลจากข้อมูล: ไม่ · Zero retention: ใช่"
    ),
    OpenCodeModelGuideItem(
      id: "kimi-k3.1-pro",
      name: "Kimi K3.1 Pro",
      modelRef: "opencode-go/kimi-k3.1-pro",
      group: .go,
      context: "1,048,576",
      quota: OpenCodeQuota(five: 588, week: 1470, month: 2940, usd: 60),
      strengths: ["เขียนโค้ด", "สร้างงาน 3D", "วิจัยการเงิน", "reasoning ต่อเนื่อง"],
      best: "งานเชิงวิเคราะห์การเงินและงานสร้างสรรค์ 3D",
      privacy: "ฝึกโมเดลจากข้อมูล: ไม่ · Zero retention: ใช่"
    ),
    OpenCodeModelGuideItem(
      id: "minimax-m4",
      name: "MiniMax M4",
      modelRef: "opencode-go/minimax-m4",
      group: .go,
      context: "1,000,000",
      quota: OpenCodeQuota(five: 790, week: 1975, month: 3950, usd: 15),
      strengths: ["เขียนโค้ดระยะยาว", "agent", "รับภาพเป็น input"],
      best: "งาน agent ที่มีขั้นตอนยาวและต้องการ output ยาว",
      privacy: "ฝึกโมเดลจากข้อมูล: ไม่ · Zero retention: ใช่"
    ),
    OpenCodeModelGuideItem(
      id: "deepseek-v4-pro",
      name: "DeepSeek V4 Pro",
      modelRef: "opencode-go/deepseek-v4-pro",
      group: .go,
      context: "1,000,000",
      quota: OpenCodeQuota(five: 1040, week: 2600, month: 5200, usd: 15),
      strengths: ["เขียนโค้ด", "reasoning", "agent ที่รันนาน"],
      best: "งานเขียนโค้ดและดีบักที่ใช้ context ยาวมาก",
      privacy: "ฝึกโมเดลจากข้อมูล: ไม่ · Zero retention: ใช่"
    ),
    OpenCodeModelGuideItem(
      id: "hy4-preview",
      name: "Hy4 preview",
      modelRef: "opencode-go/hy4-preview",
      group: .go,
      context: "1,048,576",
      quota: OpenCodeQuota(five: 1350, week: 3375, month: 6750, usd: 30),
      strengths: ["งาน agent", "งานที่ซับซ้อนหลายขั้นตอน"],
      best: "ทดลองงาน agent ของรุ่นใหม่ (เป็นรุ่น preview)",
      privacy: "ฝึกโมเดลจากข้อมูล: ไม่ · Zero retention: ใช่"
    ),
    OpenCodeModelGuideItem(
      id: "gpt-5.6-luna",
      name: "GPT-5.6 Luna",
      modelRef: "opencode-go/gpt-5.6-luna",
      group: .go,
      context: "1,050,000",
      quota: OpenCodeQuota(five: 2050, week: 5125, month: 10250, usd: 15),
      strengths: ["ประหยัดและเร็ว", "งานปริมาณมาก", "รับภาพและ PDF"],
      best: "งานที่ทำซ้ำจำนวนมาก เช่น สรุป จัดหมวด หรือแก้โค้ดเล็ก ๆ",
      privacy: "ฝึกโมเดลจากข้อมูล: ไม่ · Zero retention: ไม่"
    ),
    OpenCodeModelGuideItem(
      id: "glm-5.3",
      name: "GLM-5.3",
      modelRef: "opencode-go/glm-5.3",
      group: .go,
      context: "1,000,000",
      quota: OpenCodeQuota(five: 2640, week: 6600, month: 13200, usd: 200),
      strengths: ["เขียนโค้ดระยะยาว", "agent", "ส่งมอบโปรเจกต์"],
      best: "งานโปรเจกต์ยาวที่ต้องการความต่อเนื่อง",
      privacy: "ฝึกโมเดลจากข้อมูล: ไม่ · Zero retention: ใช่"
    ),
    OpenCodeModelGuideItem(
      id: "hy4",
      name: "Hy4",
      modelRef: "opencode-go/hy4",
      group: .go,
      context: "1,048,576",
      quota: OpenCodeQuota(five: 2710, week: 6775, month: 13550, usd: 60),
      strengths: ["งาน agent", "รับภาพเป็น input", "งานผลิตภาพรวม"],
      best: "งาน agent ที่มีภาพประกอบ",
      privacy: "ฝึกโมเดลจากข้อมูล: ไม่ · Zero retention: ใช่"
    ),
    OpenCodeModelGuideItem(
      id: "minimax-m3",
      name: "MiniMax-M3",
      modelRef: "opencode-go/minimax-m3",
      group: .go,
      context: "1,000,000",
      quota: OpenCodeQuota(five: 3210, week: 8025, month: 16050, usd: 60),
      strengths: ["เขียนโค้ดและ reasoning ที่ context ยาว", "agent", "รับภาพและวิดีโอ"],
      best: "งานโค้ดขนาดกลางถึงใหญ่ที่ต้องการราคาไม่สูง",
      privacy: "ฝึกโมเดลจากข้อมูล: ไม่ · Zero retention: ใช่"
    ),
    OpenCodeModelGuideItem(
      id: "mimo-v2.6-pro",
      name: "MiMo-V2.6-Pro",
      modelRef: "opencode-go/mimo-v2.6-pro",
      group: .go,
      context: "1,048,576",
      quota: OpenCodeQuota(five: 3260, week: 8150, month: 16300, usd: 15),
      strengths: ["reasoning หลายรูปแบบ", "เขียนโค้ดและ agent", "รับเสียงและวิดีโอ"],
      best: "งาน agent ที่ต้องใช้เหตุผลและรับ input หลายแบบ",
      privacy: "ฝึกโมเดลจากข้อมูล: ไม่ · Zero retention: ใช่"
    ),
    OpenCodeModelGuideItem(
      id: "claude-haiku-5-5",
      name: "Claude Haiku 5.5",
      modelRef: "opencode-go/claude-haiku-5-5",
      group: .go,
      context: "1,000,000",
      quota: OpenCodeQuota(five: 3850, week: 9625, month: 19250, usd: 15),
      strengths: ["ตอบเร็ว", "จัดหมวดหมู่ (classification)", "agent เบา ๆ", "รับภาพและ PDF"],
      best: "งานที่ต้องการความเร็ว เช่น แชต จัดหมวด หรือ agent ย่อย",
      privacy: "ฝึกโมเดลจากข้อมูล: ไม่ · Zero retention: ไม่"
    ),
    OpenCodeModelGuideItem(
      id: "minimax-m3.1-flash",
      name: "MiniMax M3.1 Flash",
      modelRef: "opencode-go/minimax-m3.1-flash",
      group: .go,
      context: "1,000,000",
      quota: OpenCodeQuota(five: 3880, week: 9700, month: 19400, usd: 20),
      strengths: ["เขียนโค้ดเร็ว", "ปรับระดับการคิดได้", "output ยาวมาก (512K)"],
      best: "งานโค้ดที่ต้องการ output ยาว หรือต้องการปรับความลึกของการคิด",
      privacy: "ฝึกโมเดลจากข้อมูล: ไม่ · Zero retention: ใช่"
    ),
    OpenCodeModelGuideItem(
      id: "gpt-6-luna",
      name: "GPT-6 Luna",
      modelRef: "opencode-go/gpt-6-luna",
      group: .go,
      context: "1,050,000",
      quota: OpenCodeQuota(five: 4230, week: 10575, month: 21150, usd: 15),
      strengths: ["งานปริมาณมาก", "ประหยัด", "รับภาพและ PDF"],
      best: "งานทำซ้ำจำนวนมากที่ต้องการความแม่นยำพอสมควร",
      privacy: "ฝึกโมเดลจากข้อมูล: ไม่ · Zero retention: ไม่"
    ),
    OpenCodeModelGuideItem(
      id: "hy3",
      name: "Hy3",
      modelRef: "opencode-go/hy3",
      group: .go,
      context: "256,000",
      quota: OpenCodeQuota(five: 4300, week: 10750, month: 21500, usd: 60),
      strengths: ["เขียนโค้ด", "ทำตามคำสั่งได้แม่น", "agent"],
      best: "งานโค้ดที่ต้องทำตาม instruction อย่างเคร่งครัด",
      privacy: "ฝึกโมเดลจากข้อมูล: ไม่ · Zero retention: ใช่"
    ),
    OpenCodeModelGuideItem(
      id: "qwen3.7-plus",
      name: "Qwen3.7 Plus",
      modelRef: "opencode-go/qwen3.7-plus",
      group: .go,
      context: "1,000,000",
      quota: OpenCodeQuota(five: 4310, week: 10775, month: 21550, usd: 60),
      strengths: ["วิเคราะห์ภาพ", "วางแผน", "ใช้เครื่องมือ (tool use)"],
      best: "งานวางแผนที่มีภาพประกอบ",
      privacy: "ฝึกโมเดลจากข้อมูล: ไม่ · Zero retention: ใช่"
    ),
    OpenCodeModelGuideItem(
      id: "qwen3.8-flash",
      name: "Qwen3.8 Flash",
      modelRef: "opencode-go/qwen3.8-flash",
      group: .go,
      context: "1,000,000",
      quota: OpenCodeQuota(five: 5400, week: 13500, month: 27000, usd: 30),
      strengths: ["อ่านเอกสารและภาพ", "agent ที่ใช้ภาพ", "ประหยัดกว่า Max"],
      best: "อ่าน PDF หรือ screenshot แล้วดำเนินการต่อ",
      privacy: "ฝึกโมเดลจากข้อมูล: ไม่ · Zero retention: ใช่"
    ),
    OpenCodeModelGuideItem(
      id: "glm-5.3-flash",
      name: "GLM-5.3-Flash",
      modelRef: "opencode-go/glm-5.3-flash",
      group: .go,
      context: "1,000,000",
      quota: OpenCodeQuota(five: 6320, week: 15800, month: 31600, usd: 60),
      strengths: ["เขียนโค้ดประหยัด", "agent ระยะยาว", "รับวิดีโอและภาพ"],
      best: "งานโค้ดทั่วไปและ agent ที่ต้องการราคาต่ำ",
      privacy: "ฝึกโมเดลจากข้อมูล: ไม่ · Zero retention: ใช่"
    ),
    OpenCodeModelGuideItem(
      id: "longcat-2.5",
      name: "LongCat-2.5",
      modelRef: "opencode-go/longcat-2.5",
      group: .go,
      context: "1,000,000",
      quota: OpenCodeQuota(five: 11400, week: 28500, month: 57000, usd: 60),
      strengths: ["เขียนโค้ดและ agent ระยะยาว", "context 1M", "เข้าใจภาพ"],
      best: "งานอ่านโค้ดหรือเอกสารขนาดใหญ่มาก (ต้องเปิด Global region)",
      privacy: "ฝึกโมเดลจากข้อมูล: ไม่ · Zero retention: ใช่"
    ),
    OpenCodeModelGuideItem(
      id: "mimo-v2.6-flash",
      name: "MiMo-V2.6-Flash",
      modelRef: "opencode-go/mimo-v2.6-flash",
      group: .go,
      context: "1,048,576",
      quota: OpenCodeQuota(five: 30100, week: 75250, month: 150500, usd: 60),
      strengths: ["ราคาถูกมาก", "ทำงานอัตโนมัติ (automation)", "รับเสียง ภาพ วิดีโอ"],
      best: "งาน automation และ agent ปริมาณมาก",
      privacy: "ฝึกโมเดลจากข้อมูล: ไม่ · Zero retention: ใช่"
    ),
    OpenCodeModelGuideItem(
      id: "deepseek-v4.1-flash",
      name: "DeepSeek V4.1 Flash 1017",
      modelRef: "opencode-go/deepseek-v4.1-flash",
      group: .go,
      context: "1,000,000",
      quota: OpenCodeQuota(five: 43300, week: 108250, month: 216500, usd: 100),
      strengths: ["เขียนโค้ดและดีบัก", "reasoning", "agent", "เข้าใจภาพ"],
      best: "ตัวหลักสำหรับงานโค้ดประจำวัน ที่ได้โควตาสูง",
      privacy: "ฝึกโมเดลจากข้อมูล: ไม่ · Zero retention: ใช่"
    ),
    OpenCodeModelGuideItem(
      id: "muse-spark-1.2-contributor",
      name: "Muse Spark 1.2 Contributor",
      modelRef: "opencode-go/muse-spark-1.2-contributor",
      group: .go,
      context: "1,048,576",
      quota: OpenCodeQuota(five: 45300, week: 113250, month: 226500, usd: 60),
      strengths: ["สร้างโค้ด", "ดีบักที่ซับซ้อน", "เข้าใจทั้งโค้ดเบส", "ราคาถูกมาก"],
      best: "ดีบักและเข้าใจโค้ดเบสใหญ่ แต่ต้องยอมให้ใช้ข้อมูลเทรน",
      privacy: "ฝึกโมเดลจากข้อมูล: ใช่ · Zero retention: ไม่"
    ),
    OpenCodeModelGuideItem(
      id: "muse-spark-1.3-contributor",
      name: "Muse Spark 1.3 Contributor",
      modelRef: "opencode-go/muse-spark-1.3-contributor",
      group: .go,
      context: "1,048,576",
      quota: OpenCodeQuota(five: 45300, week: 113250, month: 226500, usd: 60),
      strengths: ["reasoning หลายรูปแบบ", "เขียนโค้ดและ agent", "รับ PDF เสียง วิดีโอ"],
      best: "งาน agent หลายรูปแบบ แต่ต้องยอมให้ใช้ข้อมูลเทรน",
      privacy: "ฝึกโมเดลจากข้อมูล: ใช่ · Zero retention: ไม่"
    ),
    OpenCodeModelGuideItem(
      id: "hy4-flash",
      name: "Hy4 flash",
      modelRef: "opencode-go/hy4-flash",
      group: .go,
      context: "1,048,576",
      quota: OpenCodeQuota(five: 60700, week: 151750, month: 303500, usd: 100),
      strengths: ["ราคาต่ำ", "งาน agent ทั่วไป", "เข้าใจภาพ", "context 1M"],
      best: "งานประจำวันที่ต้องการโควตาเยอะที่สุดของ Go",
      privacy: "ฝึกโมเดลจากข้อมูล: ไม่ · Zero retention: ใช่"
    ),
    OpenCodeModelGuideItem(
      id: "beam-contributor",
      name: "Beam Contributor",
      modelRef: "opencode-go/beam-contributor",
      group: .go,
      context: "1,048,576",
      quota: nil,
      strengths: ["เขียนโค้ดและ agent", "reasoning", "ฟรีไม่นับโควตา"],
      best: "ทดลองงานโค้ดโดยไม่กระทบโควตา แต่ต้องยอมให้ใช้ข้อมูลเทรน",
      privacy: "ฝึกโมเดลจากข้อมูล: ใช่ · Zero retention: ไม่"
    ),
    OpenCodeModelGuideItem(
      id: "iceman-contributor-free",
      name: "Iceman Contributor Free",
      modelRef: "opencode-go/iceman-contributor-free",
      group: .go,
      context: "262,144",
      quota: nil,
      strengths: ["ทดลองใช้งานฟรี (stealth)", "ไม่นับโควตา"],
      best: "ทดสอบงานทั่วไปโดยไม่กระทบโควตา แต่ต้องยอมให้ใช้ข้อมูลเทรน",
      privacy: "ฝึกโมเดลจากข้อมูล: ใช่ · Zero retention: ไม่"
    ),
    OpenCodeModelGuideItem(
      id: "big-pickle",
      name: "Big Pickle",
      modelRef: "opencode/big-pickle",
      group: .free,
      context: "200,000",
      quota: nil,
      strengths: ["คิดวิเคราะห์เป็นขั้นตอน", "แก้ปัญหาหลายขั้น", "ใช้เครื่องมือ (tool use)"],
      best: "โจทย์ที่ต้องคิดรอบคอบ หรือไล่ logic ทีละขั้น",
      privacy: "ข้อมูลอาจถูกใช้ปรับปรุงโมเดลในช่วงฟรี"
    ),
    OpenCodeModelGuideItem(
      id: "tidepool-alpha-free",
      name: "Tidepool Alpha Free",
      modelRef: "opencode/tidepool-alpha-free",
      group: .free,
      context: "-",
      quota: nil,
      strengths: ["ยังไม่มีข้อมูลจากเอกสารโดยตรง"],
      best: "ทดลองใช้งานทั่วไป แล้วประเมินผลเอง",
      privacy: "ข้อมูลถูกเก็บและใช้ปรับปรุงโมเดลในช่วงฟรี"
    ),
    OpenCodeModelGuideItem(
      id: "seaglass-alpha-free",
      name: "Seaglass Alpha Free",
      modelRef: "opencode/seaglass-alpha-free",
      group: .free,
      context: "-",
      quota: nil,
      strengths: ["reasoning (ตามคำอธิบาย)"],
      best: "ทดลองงานที่ต้องคิดเป็นขั้นตอน",
      privacy: "ข้อมูลถูกเก็บและใช้ปรับปรุงโมเดลในช่วงฟรี"
    ),
    OpenCodeModelGuideItem(
      id: "iceman-free",
      name: "Iceman Free",
      modelRef: "opencode/iceman-free",
      group: .free,
      context: "262,144",
      quota: nil,
      strengths: ["ทดลองทั่วไป (stealth)"],
      best: "ทดสอบงานทั่วไปและเปรียบเทียบกับโมเดลอื่น",
      privacy: "ข้อมูลถูกเก็บและใช้ปรับปรุงโมเดลในช่วงฟรี"
    ),
    OpenCodeModelGuideItem(
      id: "deepseek-v4.1-flash-free",
      name: "DeepSeek V4.1 Flash Free",
      modelRef: "opencode/deepseek-v4.1-flash-free",
      group: .free,
      context: "200,000",
      quota: nil,
      strengths: ["เขียนโค้ดและดีบัก", "reasoning", "agent", "เข้าใจภาพ"],
      best: "ตัวหลักที่แนะนำสำหรับงานโค้ดฟรี",
      privacy: "Zero-retention (ไม่เก็บและไม่นำไปเทรน)"
    ),
    OpenCodeModelGuideItem(
      id: "mimo-v2.6-flash-free",
      name: "MiMo-V2.6-Flash Free",
      modelRef: "opencode/mimo-v2.6-flash-free",
      group: .free,
      context: "200,000",
      quota: nil,
      strengths: ["coding agent", "automation", "รับภาพ เสียง วิดีโอ"],
      best: "งาน agent และงานอัตโนมัติ",
      privacy: "ตามนโยบาย zero-retention ของผู้ให้บริการ (ไม่ได้ระบุเป็นรายตัวในเอกสาร)"
    ),
    OpenCodeModelGuideItem(
      id: "flint-40b-free",
      name: "Flint 40B Free",
      modelRef: "opencode/flint-40b-free",
      group: .free,
      context: "-",
      quota: nil,
      strengths: ["เบามาก (2.5B active)", "coding agent แบบรันในเครื่อง"],
      best: "งานโค้ดเบา ๆ หรือทดลอง agent",
      privacy: "ข้อมูลอาจถูกใช้เทรน และเก็บไว้ 30 วัน"
    ),
    OpenCodeModelGuideItem(
      id: "hy4-flash-free",
      name: "Hy4 flash Free",
      modelRef: "opencode/hy4-flash-free",
      group: .free,
      context: "1,048,576",
      quota: nil,
      strengths: ["งาน agent ทั่วไป", "เข้าใจภาพ", "context 1M"],
      best: "งานประจำวันและงานที่มีภาพประกอบ",
      privacy: "Zero-retention (ไม่เก็บและไม่นำไปเทรน)"
    ),
    OpenCodeModelGuideItem(
      id: "nemotron-3.5-lightning-free",
      name: "Nemotron 3.5 Lightning Free",
      modelRef: "opencode/nemotron-3.5-lightning-free",
      group: .free,
      context: "-",
      quota: nil,
      strengths: ["เร็ว", "agent ที่เชื่อถือได้", "งานระดับองค์กร"],
      best: "งาน agent เร็ว ๆ แต่ห้ามส่งข้อมูลลับ",
      privacy: "เป็น trial: NVIDIA เก็บ log เพื่อพัฒนาผลิตภัณฑ์ ห้ามส่งข้อมูลส่วนตัวหรือความลับ"
    ),
    OpenCodeModelGuideItem(
      id: "nemotron-3.5-super-vl-free",
      name: "Nemotron 3.5 Super VL Free",
      modelRef: "opencode/nemotron-3.5-super-vl-free",
      group: .free,
      context: "-",
      quota: nil,
      strengths: ["รับ ภาพ และ วิดีโอ เป็น input", "reasoning", "agent ที่ใช้เครื่องมือ"],
      best: "อ่าน screenshot UI หรือวิดีโอแล้วดำเนินการต่อ",
      privacy: "เป็น trial: NVIDIA เก็บ log เพื่อพัฒนาผลิตภัณฑ์ ห้ามส่งข้อมูลส่วนตัวหรือความลับ"
    ),
    OpenCodeModelGuideItem(
      id: "jev-1.13-free",
      name: "Jev 1.13 Free",
      modelRef: "jev-1.13-free",
      group: .free,
      context: "64,000",
      quota: nil,
      strengths: ["ตัดสินใจแบบมีโครงสร้าง (ใช่/ไม่ใช่, เลือกหมวด, ให้คะแนน)", "ไม่ใช่โมเดลแชต"],
      best: "จัดหมวดหมู่หรือให้คะแนนข้อความผ่าน API (ไม่ขึ้นใน /models)",
      privacy: "ยังไม่มีรายละเอียดเรื่องการเก็บข้อมูลในเอกสาร"
    ),
  ]
}
