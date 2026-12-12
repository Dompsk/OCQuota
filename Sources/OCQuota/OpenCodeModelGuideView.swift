import AppKit
import SwiftUI

struct OpenCodeModelGuideView: View {
  @ObservedObject var store: UsageStore

  private var items: [OpenCodeModelGuideItem] {
    OpenCodeModelGuideItem.allModels.filter { $0.group == store.ocGuideGroup }
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 10) {
      VStack(alignment: .leading, spacing: 3) {
        Text(store.t("โมเดล OpenCode", "OpenCode Models"))
          .font(.system(size: 13, weight: .bold, design: .rounded))
          .foregroundStyle(.white)
        Text(store.t(
          "โควตา Go เป็นค่าประมาณ ไม่มีเพดานรายวัน · คลิกชื่อโมเดลเพื่อดูความถนัด · คลิกปุ่มคัดลอกเพื่อเอา Model ID",
          "Go quotas are estimates with no daily cap · Click a model to see its strengths · Use Copy to grab its Model ID"
        ))
        .font(.system(size: 10))
        .foregroundStyle(.secondary)
        .fixedSize(horizontal: false, vertical: true)
      }
      .padding(.horizontal, 2)

      HStack(spacing: 6) {
        groupButton(.go, title: store.t("OpenCode Go", "OpenCode Go"))
        groupButton(.free, title: store.t("โมเดลฟรี", "Free Models"))
      }

      VStack(alignment: .leading, spacing: 0) {
        ForEach(items) { item in
          modelRow(item)
          if item.id != items.last?.id {
            Divider().overlay(Color.white.opacity(0.07))
          }
        }
      }
      .background(cardBackground)
    }
  }

  private func groupButton(_ value: OpenCodeModelGuideItem.Group, title: String) -> some View {
    let isActive = store.ocGuideGroup == value
    return Button {
      store.ocGuideGroup = value
      store.ocExpandedModelID = nil
    } label: {
      Text(title)
        .font(.system(size: 11, weight: .semibold))
        .foregroundStyle(isActive ? Color.black : Color.white.opacity(0.85))
        .padding(.horizontal, 10)
        .padding(.vertical, 4)
        .background(
          Capsule().fill(isActive ? Color.white.opacity(0.92) : Color.white.opacity(0.08))
        )
    }
    .buttonStyle(.plain)
  }

  private func modelRow(_ item: OpenCodeModelGuideItem) -> some View {
    let isExpanded = store.ocExpandedModelID == item.id
    return VStack(alignment: .leading, spacing: 4) {
      HStack(alignment: .center, spacing: 6) {
        Button {
          store.ocExpandedModelID = isExpanded ? nil : item.id
        } label: {
          HStack(spacing: 6) {
            Image(systemName: isExpanded ? "chevron.down" : "chevron.right")
              .font(.system(size: 8, weight: .bold))
              .foregroundStyle(.secondary)
            Text(item.name)
              .font(.system(size: 11.5, weight: .semibold))
              .foregroundStyle(.white)
              .lineLimit(1)
            groupBadge(item.group)
          }
        }
        .buttonStyle(.plain)

        Spacer(minLength: 4)

        Button {
          copy(item)
        } label: {
          let copied = store.ocCopiedModelID == item.id
          Text(copied ? store.t("คัดลอกแล้ว", "Copied") : store.t("คัดลอก", "Copy"))
            .font(.system(size: 9.5, weight: .semibold))
            .foregroundStyle(copied ? Color(red: 0.32, green: 0.88, blue: 0.54) : Color.white.opacity(0.85))
            .padding(.horizontal, 7)
            .padding(.vertical, 2.5)
            .background(Color.white.opacity(0.10), in: Capsule())
        }
        .buttonStyle(.plain)
      }

      Text(item.modelRef)
        .font(.system(size: 10, design: .monospaced))
        .foregroundStyle(.secondary)
        .lineLimit(1)
        .textSelection(.enabled)

      CapabilityBadgeRow(
        profile: store.snapshot.modelProfilesByKey[item.modelRef] ?? store.snapshot.modelProfilesByKey[item.id],
        language: store.language,
        includeImageGenerationNegative: true
      )

      if let quota = item.quota {
        Text(store.t(
          "ต่อ 5 ชม. ≈ \(quota.five.formatted()) · สัปดาห์ ≈ \(quota.week.formatted()) · เดือน ≈ \(quota.month.formatted()) คำขอ",
          "per 5h ≈ \(quota.five.formatted()) · weekly ≈ \(quota.week.formatted()) · monthly ≈ \(quota.month.formatted()) requests"
        ))
        .font(.system(size: 9.5, weight: .medium))
        .foregroundStyle(Color.white.opacity(0.70))
      }

      Text(item.best)
        .font(.system(size: 10.5))
        .foregroundStyle(.secondary)
        .fixedSize(horizontal: false, vertical: true)

      if isExpanded {
        VStack(alignment: .leading, spacing: 3) {
          ForEach(item.strengths, id: \.self) { strength in
            Label(strength, systemImage: "checkmark")
              .font(.system(size: 10.5))
              .foregroundStyle(.white.opacity(0.85))
              .labelStyle(.titleAndIcon)
          }
          Text(item.privacy)
            .font(.system(size: 9.5))
            .foregroundStyle(.secondary)
            .padding(.top, 3)
            .fixedSize(horizontal: false, vertical: true)
          Text(store.t("ขนาดบริบท: ", "Context: ") + item.context + " token")
            .font(.system(size: 9.5))
            .foregroundStyle(.secondary)
        }
        .padding(.top, 2)
      }
    }
    .padding(.horizontal, 10)
    .padding(.vertical, 7)
    .frame(maxWidth: .infinity, alignment: .leading)
    .contentShape(Rectangle())
  }

  private func groupBadge(_ value: OpenCodeModelGuideItem.Group) -> some View {
    Text(value == .go ? "Go" : store.t("ฟรี", "Free"))
      .font(.system(size: 8.5, weight: .semibold))
      .foregroundStyle(.white)
      .padding(.horizontal, 5)
      .padding(.vertical, 1.5)
      .background(
        value == .go ? Color(red: 0.06, green: 0.46, blue: 0.43) : Color(red: 0.71, green: 0.33, blue: 0.04),
        in: Capsule()
      )
  }

  private func copy(_ item: OpenCodeModelGuideItem) {
    NSPasteboard.general.clearContents()
    NSPasteboard.general.setString(item.modelRef, forType: .string)
    store.ocCopiedModelID = item.id
    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak store] in
      if store?.ocCopiedModelID == item.id { store?.ocCopiedModelID = nil }
    }
  }

  private var cardBackground: some View {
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
          .strokeBorder(Color.white.opacity(isBlack ? 0.13 : 0.24), lineWidth: 0.75)
      )
  }
}
