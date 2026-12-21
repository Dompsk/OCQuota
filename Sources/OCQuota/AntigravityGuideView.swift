import SwiftUI

struct AntigravityModelGuideItem: Identifiable {
  enum QuotaTier {
    case recommended
    case moderate
    case heavy
  }

  let id: String
  let name: String
  let bestForTH: String
  let bestForEN: String
  let quotaNoteTH: String
  let quotaNoteEN: String
  let tier: QuotaTier

  static let allModels: [AntigravityModelGuideItem] = [
    AntigravityModelGuideItem(
      id: "gemini-4-helium", name: "Gemini 4 Helium",
      bestForTH: "งานเขียนโค้ดประจำวัน", bestForEN: "Everyday coding",
      quotaNoteTH: "สมดุล", quotaNoteEN: "Balanced", tier: .moderate
    ),
    AntigravityModelGuideItem(
      id: "gemini-3.7-flash",
      name: "Gemini 3.7 Flash",
      bestForTH: "งานทั่วไป แก้โค้ดเล็กน้อย",
      bestForEN: "General tasks & quick edits",
      quotaNoteTH: "แนะนำให้ประหยัด",
      quotaNoteEN: "Quota saver",
      tier: .recommended
    ),
    AntigravityModelGuideItem(
      id: "gemini-3.6-flash",
      name: "Gemini 3.6 Flash",
      bestForTH: "งานง่าย ๆ ตอบคำถาม",
      bestForEN: "Simple tasks & Q&A",
      quotaNoteTH: "งานเบา",
      quotaNoteEN: "Lightweight",
      tier: .recommended
    ),
    AntigravityModelGuideItem(
      id: "gemini-4-hydrogen",
      name: "Gemini 4 Hydrogen",
      bestForTH: "Coding ทั่วไป ทำงาน Agent",
      bestForEN: "Everyday coding & Agent workflows",
      quotaNoteTH: "ตัวหลักที่แนะนำ",
      quotaNoteEN: "Recommended daily",
      tier: .recommended
    ),
    AntigravityModelGuideItem(
      id: "gemini-4-neon",
      name: "Gemini 4 Neon",
      bestForTH: "วิเคราะห์และเขียนโค้ดซับซ้อน",
      bestForEN: "Complex coding & analysis",
      quotaNoteTH: "งานระดับกลาง-สูง",
      quotaNoteEN: "Mid-high tier",
      tier: .moderate
    ),
    AntigravityModelGuideItem(
      id: "gemini-4-argon",
      name: "Gemini 4 Argon",
      bestForTH: "วางแผนและแก้ปัญหาซับซ้อน",
      bestForEN: "Planning & hard problem solving",
      quotaNoteTH: "งานหนัก",
      quotaNoteEN: "Heavy",
      tier: .heavy
    ),
    AntigravityModelGuideItem(
      id: "gemini-4-carbon",
      name: "Gemini 4 Carbon",
      bestForTH: "Reasoning และงานวิเคราะห์เชิงลึก",
      bestForEN: "Deep reasoning & analysis",
      quotaNoteTH: "งานหนัก",
      quotaNoteEN: "Heavy",
      tier: .heavy
    ),
    AntigravityModelGuideItem(
      id: "claude-sonnet-5.5",
      name: "Claude Sonnet 5.5",
      bestForTH: "Frontend, Coding, Refactor",
      bestForEN: "Frontend, coding & refactoring",
      quotaNoteTH: "งานคุณภาพสูง",
      quotaNoteEN: "High quality",
      tier: .moderate
    ),
    AntigravityModelGuideItem(
      id: "claude-opus-5.5",
      name: "Claude Opus 5.5",
      bestForTH: "Architecture, Debugging ยาก",
      bestForEN: "Architecture & deep debugging",
      quotaNoteTH: "เก็บไว้ใช้เฉพาะงานสำคัญ",
      quotaNoteEN: "Save for critical tasks",
      tier: .heavy
    ),
  ]
}

struct AntigravityGuideView: View {
  @ObservedObject var store: UsageStore

  var body: some View {
    VStack(alignment: .leading, spacing: 10) {
      // Title & Reference Date Card
      VStack(alignment: .leading, spacing: 3) {
        Text(store.t("เปรียบเทียบโมเดล Antigravity", "Antigravity Model Comparison"))
          .font(.system(size: 13, weight: .bold, design: .rounded))
          .foregroundStyle(.white)
        Text(store.t(
          "อ้างอิงรายการโมเดลและเอกสาร Antigravity ล่าสุด ณ 21 ธันวาคม 2026\nlow เร็วและประหยัด · medium สมดุล · high วิเคราะห์ลึก ใช้โควต้าสูง",
          "Based on the latest Antigravity model catalog as of Dec 21, 2026\nlow is fast and light · medium is balanced · high reasons more deeply and uses more quota"
        ))
        .font(.system(size: 10))
        .foregroundStyle(.secondary)
      }
      .padding(.horizontal, 2)

      // Model Comparison Table Card
      VStack(alignment: .leading, spacing: 0) {
        // Table Header
        HStack(spacing: 6) {
          Text(store.t("โมเดล", "Model"))
            .frame(maxWidth: .infinity, alignment: .leading)
          Text(store.t("แนวทางใช้โควต้า", "Quota Guide"))
            .frame(alignment: .trailing)
        }
        .font(.system(size: 10, weight: .semibold))
        .foregroundStyle(.secondary)
        .padding(.horizontal, 10)
        .padding(.vertical, 7)

        Divider().overlay(Color.white.opacity(0.10))

        ForEach(AntigravityModelGuideItem.allModels) { item in
          let isActiveModel = store.agSelectedModel == item.name
          Button {
            store.setAntigravityModel(item.name)
          } label: {
            VStack(alignment: .leading, spacing: 3) {
              HStack(alignment: .center, spacing: 6) {
                HStack(spacing: 4) {
                  if isActiveModel {
                    Image(systemName: "checkmark.circle.fill")
                      .font(.system(size: 9.5, weight: .semibold))
                      .foregroundStyle(Color(red: 0.30, green: 0.85, blue: 0.55))
                  }
                  Text(item.name)
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                }
                Spacer(minLength: 4)
                quotaBadge(for: item)
              }

              Text(store.t(item.bestForTH, item.bestForEN))
                .font(.system(size: 10.5))
                .foregroundStyle(.secondary)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(isActiveModel ? Color.white.opacity(0.06) : Color.clear)
            .contentShape(Rectangle())
          }
          .buttonStyle(.plain)

          if item.id != AntigravityModelGuideItem.allModels.last?.id {
            Divider().overlay(Color.white.opacity(0.07))
          }
        }
      }
      .background(guideCardBackground)

      // Quick Quota Saving Tips
      VStack(alignment: .leading, spacing: 5) {
        Label(store.t("ทิปส์บริหารโควต้า 5 ชม.", "5-Hour Quota Tips"), systemImage: "lightbulb.fill")
          .font(.caption2.weight(.semibold))
          .foregroundStyle(.secondary)
        Text(store.t(
          "• งานทั่วไปและ Agent หลักแนะนำใช้ Gemini 4 Hydrogen หรือ 3.7 Flash เพื่อประหยัดโควต้า\n• เก็บ Neon / Argon / Carbon และ Claude Opus 5.5 ไว้ใช้เฉพาะงานออกแบบหรือแก้บั๊กซับซ้อน\n• คลิกที่ชื่อโมเดลด้านบนเพื่อตั้งเป็นโมเดลที่กำลังติดตามได้ทันที",
          "• Use Gemini 4 Hydrogen or 3.7 Flash for everyday coding & agent work to conserve quota.\n• Reserve Neon, Argon, Carbon, and Claude Opus 5.5 for complex architecture or debugging.\n• Click any model row above to set it as your active tracked model."
        ))
        .font(.system(size: 10))
        .foregroundStyle(.secondary)
        .fixedSize(horizontal: false, vertical: true)
      }
      .padding(10)
      .frame(maxWidth: .infinity, alignment: .leading)
      .background(guideCardBackground)
    }
  }

  @ViewBuilder
  private func quotaBadge(for item: AntigravityModelGuideItem) -> some View {
    let text = store.t(item.quotaNoteTH, item.quotaNoteEN)
    switch item.tier {
    case .recommended:
      Text(text)
        .font(.system(size: 9.5, weight: .semibold))
        .foregroundStyle(Color(red: 0.32, green: 0.88, blue: 0.54))
        .padding(.horizontal, 7)
        .padding(.vertical, 2.5)
        .background(Color(red: 0.10, green: 0.36, blue: 0.22).opacity(0.55), in: Capsule())
        .overlay(
          Capsule().strokeBorder(Color(red: 0.28, green: 0.80, blue: 0.48).opacity(0.28), lineWidth: 0.6)
        )
        .fixedSize()
    case .moderate:
      Text(text)
        .font(.system(size: 9.5, weight: .medium))
        .foregroundStyle(Color.white.opacity(0.76))
        .fixedSize()
    case .heavy:
      Text(text)
        .font(.system(size: 9.5, weight: .medium))
        .foregroundStyle(Color.white.opacity(0.60))
        .fixedSize()
    }
  }

  private var guideCardBackground: some View {
    let isBlack = store.popoverTheme == .blackGlass
    return RoundedRectangle(cornerRadius: 14, style: .continuous)
      .fill(
        LinearGradient(
          colors: isBlack
            ? [Color.white.opacity(0.06), Color.white.opacity(0.025)]
            : [Color.white.opacity(0.10), Color.white.opacity(0.04)],
          startPoint: .topLeading,
          endPoint: .bottomTrailing
        )
      )
      .overlay(
        RoundedRectangle(cornerRadius: 14, style: .continuous)
          .strokeBorder(
            LinearGradient(
              colors: isBlack
                ? [Color.white.opacity(0.13), Color.white.opacity(0.04)]
                : [Color.white.opacity(0.24), Color.white.opacity(0.06)],
              startPoint: .topLeading,
              endPoint: .bottomTrailing
            ),
            lineWidth: 0.75
          )
      )
  }
}
