import AppKit
import OCQuotaCore
import SwiftUI

struct QuotaPopoverView: View {
  @ObservedObject var store: UsageStore

  private var snap: UsageSnapshot { store.snapshot }

  var body: some View {
    let isCompactNow = store.menuDropdownCompact && !store.showSettings && !store.showAGGuide
    VStack(alignment: .leading, spacing: isCompactNow ? 9 : 11) {
      headerSection

      if store.showSettings {
        ScrollView(.vertical, showsIndicators: false) {
          SettingsContentView(store: store)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(height: 416)
      } else if store.showAGGuide {
        ScrollView(.vertical, showsIndicators: false) {
          AntigravityGuideView(store: store)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(height: 416)
      } else if store.menuDropdownCompact {
        compactDropdownContent
      } else {
        glassTabPicker

        ScrollView(.vertical, showsIndicators: false) {
          VStack(alignment: .leading, spacing: 10) {
            if let error = snap.errorMessage, store.selectedTab == .opencode {
              errorCard(error)
            }

            switch store.selectedTab {
            case .opencode:
              openCodeTabContent
            case .providers:
              providersTabContent
            case .otherTools:
              otherToolsTabContent
            }
          }
          .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(height: 390)
      }

      Divider()
        .overlay(Color.white.opacity(0.12))
      footerSection
    }
    .padding(isCompactNow ? 13 : 15)
    .frame(width: isCompactNow ? 356 : 388)
  }

  private var glassTabPicker: some View {
    HStack(spacing: 4) {
      ForEach(PopoverTab.allCases) { tab in
        let isSelected = store.selectedTab == tab
        Button {
          withAnimation(.spring(response: 0.28, dampingFraction: 0.76)) {
            store.selectedTab = tab
          }
        } label: {
          Text(tab.label(for: store.language))
            .font(.system(size: 11.5, weight: isSelected ? .semibold : .medium, design: .rounded))
            .foregroundStyle(isSelected ? .white : .secondary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 6)
            .background(
              Group {
                if isSelected {
                  RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(
                      LinearGradient(
                        colors: [Color.white.opacity(0.22), Color.white.opacity(0.10)],
                        startPoint: .top,
                        endPoint: .bottom
                      )
                    )
                    .overlay(
                      RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.28), lineWidth: 0.75)
                    )
                    .shadow(color: Color.black.opacity(0.22), radius: 4, x: 0, y: 2)
                }
              }
            )
        }
        .buttonStyle(BouncyButtonStyle(pressedScale: 0.96))
        .focusEffectDisabled()
      }
    }
    .padding(3)
    .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    .overlay(
      RoundedRectangle(cornerRadius: 12, style: .continuous)
        .strokeBorder(Color.white.opacity(0.12), lineWidth: 0.75)
    )
  }

  // MARK: - Compact View

  private var compactDropdownContent: some View {
    VStack(alignment: .leading, spacing: 8) {
      if let error = snap.errorMessage {
        errorCard(error)
      } else if snap.limit > 0 {
        VStack(alignment: .leading, spacing: 6) {
          HStack(alignment: .firstTextBaseline) {
            Text(snap.sessionName.isEmpty ? "OpenCode" : snap.sessionName)
              .font(.caption.weight(.semibold))
              .lineLimit(1)
              .truncationMode(.tail)
            Spacer(minLength: 6)
            if !snap.modelName.isEmpty {
              Text(snap.modelName)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
            }
          }

          HStack(alignment: .firstTextBaseline) {
            Text(ContextMath.grouped(snap.remaining))
              .font(.title2.bold())
              .foregroundStyle(levelColor(snap.level))
              .monospacedDigit()
            Text(store.t("tokens เหลือ", "tokens left"))
              .font(.caption2)
              .foregroundStyle(.secondary)
            Spacer()
            Text("\(snap.remainingPercent)%")
              .font(.headline.bold())
              .foregroundStyle(levelColor(snap.level))
              .monospacedDigit()
          }

          progressBar(
            ratio: Double(snap.used) / Double(max(1, snap.limit)),
            tint: levelColor(snap.level)
          )

          HStack(spacing: 6) {
            Text("\(store.t("ใช้", "Used")) \(ContextMath.compactCount(snap.used)) / \(ContextMath.compactCount(snap.limit))")
              .font(.caption2)
              .foregroundStyle(.secondary)
              .monospacedDigit()
            if let burn = snap.burnRate {
              Text("~\(burn.estimatedTurnsRemaining) \(store.t("รอบ", "turns"))")
                .font(.caption2.weight(.medium))
                .foregroundStyle(store.popoverTheme == .blackGlass ? Color.white.opacity(0.78) : .cyan)
                .monospacedDigit()
            } else if let tok = snap.lastTokens, let hit = ContextMath.cacheHitPercent(tokens: tok), hit > 0 {
              Text("Cache \(hit)%")
                .font(.caption2.weight(.medium))
                .foregroundStyle(store.popoverTheme == .blackGlass ? Color.white.opacity(0.75) : .mint)
                .monospacedDigit()
            }
            if store.isAIResponding {
              Text(String(format: "⚡ %.1fs", store.liveResponseElapsed))
                .font(.caption2.weight(.semibold))
                .foregroundStyle(store.popoverTheme == .blackGlass ? .white : .yellow)
                .monospacedDigit()
            }
            Spacer()
            Button(store.copiedCompact ? store.t("คัดลอกแล้ว ✓", "Copied ✓") : "/compact") {
              store.copyCompactCommand()
            }
            .buttonStyle(.bordered)
            .controlSize(.mini)
          }
        }
        .padding(11)
        .background(glassSurfaceBackground(cornerRadius: 14))
      } else {
        Text(snap.detail)
          .font(.caption)
          .foregroundStyle(.secondary)
      }

      HStack(spacing: 8) {
        if let orCard = snap.providers.first(where: { $0.id == "openrouter" && $0.isOnline }),
           let pct = orCard.progressRemainingPercent
        {
          Label("OR \(pct)%", systemImage: "network")
            .font(.caption2)
            .foregroundStyle(.secondary)
            .monospacedDigit()
        }
        if let daily = snap.dailyUsage {
          Label("\(store.t("วันนี้", "Today")) \(ContextMath.compactCount(daily.tokens.totalTokens))", systemImage: "clock.arrow.circlepath")
            .font(.caption2)
            .foregroundStyle(.secondary)
            .monospacedDigit()
        }
        Spacer(minLength: 4)
        Button {
          withAnimation(.spring(response: 0.30, dampingFraction: 0.78)) {
            store.toggleCompactAGDetail()
          }
        } label: {
          HStack(spacing: 4) {
            Image(systemName: "sparkles")
              .font(.system(size: 9.5, weight: .semibold))
            Text("AG \(store.agPercentDisplayShort)")
              .font(.caption2.weight(.semibold))
              .monospacedDigit()
            Image(systemName: store.compactShowAGDetail ? "chevron.up" : "chevron.down")
              .font(.system(size: 8, weight: .semibold))
          }
          .foregroundStyle(
            store.compactShowAGDetail
              ? .white
              : (store.popoverTheme == .blackGlass ? Color.white.opacity(0.84) : .indigo)
          )
          .padding(.horizontal, 8)
          .padding(.vertical, 3)
          .background(
            store.compactShowAGDetail
              ? Color.white.opacity(0.18)
              : Color.white.opacity(0.08),
            in: Capsule()
          )
          .overlay(
            Capsule().strokeBorder(Color.white.opacity(store.compactShowAGDetail ? 0.28 : 0.14), lineWidth: 0.7)
          )
        }
        .buttonStyle(BouncyButtonStyle())
        .focusEffectDisabled()
        .help(store.t("กดเพื่อดู/ตั้งค่าโควต้า Antigravity แบบย่อ", "Toggle Antigravity quick quota drawer"))
      }
      .padding(.horizontal, 2)

      if store.compactShowAGDetail {
        compactAntigravityDrawer
          .transition(.opacity.combined(with: .move(edge: .top)))
      }
    }
  }

  private var compactAntigravityDrawer: some View {
    let ag = snap.antigravityActivity
    let status = store.agStatus
    let est = store.agQuotaEstimate
    let isBlack = store.popoverTheme == .blackGlass
    let accent: Color = status.isResetDue
      ? (isBlack ? .white : .green)
      : quotaColor(remainingPercent: est.percent, limited: est.percent == 0)

    return VStack(alignment: .leading, spacing: 6) {
      HStack(spacing: 6) {
        Label("Antigravity · \(store.agSelectedModel)", systemImage: "sparkles")
          .font(.caption2.weight(.semibold))
          .lineLimit(1)
        Spacer()
        Text(store.agPercentDisplayShort)
          .font(.caption.bold())
          .foregroundStyle(accent)
          .monospacedDigit()
      }

      progressBar(ratio: Double(est.percent) / 100.0, tint: accent)

      HStack(spacing: 6) {
        Text("↻ \(status.resetText)")
          .font(.system(size: 10))
          .foregroundStyle(.secondary)
          .lineLimit(1)
          .monospacedDigit()
        Spacer(minLength: 4)
        Text("\(ag.turnsInWindow)/\(est.referenceTurns) \(store.t("รอบ", "turns"))")
          .font(.system(size: 9.5))
          .foregroundStyle(.secondary)
          .monospacedDigit()
      }

      HStack(spacing: 6) {
        Button(store.t("เริ่ม 5 ชม.", "Start 5h")) {
          store.startAntigravity5hWindow()
        }
        .buttonStyle(.bordered)
        .controlSize(.mini)

        Menu {
          Button(store.t("อัตโนมัติ (~\(est.percent)%)", "Auto (~\(est.percent)%)")) {
            store.setAntigravityManualPercent(nil)
          }
          Divider()
          ForEach([100, 75, 50, 25, 10, 0], id: \.self) { pct in
            Button("Calibrate \(pct)%") { store.setAntigravityManualPercent(pct) }
          }
        } label: {
          Text(store.t("Calibrate %", "Calibrate %"))
            .font(.caption2.weight(.medium))
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background(Color.white.opacity(0.09), in: RoundedRectangle(cornerRadius: 5))
        }
        .menuStyle(.borderlessButton)

        Spacer()

        Button(store.t("คู่มือ", "Guide")) {
          store.toggleAGGuide()
        }
        .buttonStyle(.link)
        .font(.caption2)

        Button(store.t("เปิดเต็ม ↗", "Full ↗")) {
          store.openAntigravityTabInFullView()
        }
        .buttonStyle(.link)
        .font(.caption2)
      }
    }
    .padding(10)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(glassSurfaceBackground(cornerRadius: 12))
  }

  // MARK: - Header

  private var headerSection: some View {
    HStack(alignment: .center, spacing: 7) {
      if store.showSettings || store.showAGGuide {
        Button {
          if store.showSettings {
            store.toggleSettings()
          } else {
            store.toggleAGGuide()
          }
        } label: {
          HStack(spacing: 3) {
            Image(systemName: "chevron.left")
              .font(.caption.weight(.semibold))
            Text(store.t("กลับ", "Back"))
              .font(.caption.weight(.semibold))
          }
          .padding(.horizontal, 8)
          .padding(.vertical, 4)
          .background(Color.white.opacity(0.10), in: Capsule())
          .overlay(Capsule().strokeBorder(Color.white.opacity(0.18), lineWidth: 0.7))
        }
        .buttonStyle(BouncyButtonStyle())
        .focusEffectDisabled()

        Text(store.showSettings ? store.t("ตั้งค่า", "Settings") : store.t("คู่มือ Antigravity", "Antigravity Guide"))
          .font(.system(size: 14, weight: .bold, design: .rounded))
      } else {
        Text("OCQuota")
          .font(.system(size: 14.5, weight: .bold, design: .rounded))
          .fixedSize()
        statusBadge
      }
      Spacer(minLength: 4)
      if store.menuDropdownPinned {
        Image(systemName: "pin.fill")
          .font(.caption2)
          .foregroundStyle(.orange)
          .help(store.t("ปักเปิดค้างอยู่ (คลิกที่แถบเมนูหรือนอกหน้าต่างเพื่อปิด)", "Pinned open (click menu bar or outside to close)"))
      }
      if !store.showSettings && !store.showAGGuide {
        if store.isRefreshing {
          ProgressView()
            .controlSize(.small)
            .scaleEffect(0.75)
        } else {
          HStack(spacing: 4) {
            if store.sseConnected {
              Circle()
                .fill(store.popoverTheme == .blackGlass ? Color.white.opacity(0.82) : Color.green)
                .frame(width: 5, height: 5)
                .help(store.t("เชื่อมต่อ SSE Live แล้ว (อัปเดตเรียลไทม์)", "SSE Live stream connected"))
            }
            Text(timeString(snap.updatedAt))
              .font(.caption2)
              .foregroundStyle(.secondary)
              .monospacedDigit()
              .fixedSize()
          }
        }
        Button {
          store.toggleMenuDropdownCompact()
        } label: {
          Image(systemName: store.menuDropdownCompact ? "arrow.up.left.and.arrow.down.right" : "arrow.down.right.and.arrow.up.left")
            .font(.system(size: 10, weight: .semibold))
            .foregroundStyle(.primary.opacity(0.82))
            .frame(width: 24, height: 24)
            .background(Color.white.opacity(0.10), in: Circle())
            .overlay(Circle().strokeBorder(Color.white.opacity(0.18), lineWidth: 0.7))
        }
        .buttonStyle(BouncyButtonStyle())
        .focusEffectDisabled()
        .help(store.menuDropdownCompact ? store.t("ขยายหน้าต่างเต็ม", "Expand view") : store.t("ย่อหน้าต่างให้กะทัดรัด", "Compact view"))
      }
      Button {
        store.toggleSettings()
      } label: {
        ZStack(alignment: .topTrailing) {
          Image(systemName: "gearshape.fill")
            .font(.system(size: 10.5, weight: .semibold))
            .foregroundStyle(store.showSettings ? .white : .primary.opacity(0.82))
            .frame(width: 24, height: 24)
            .background(
              store.showSettings ? Color.accentColor.opacity(0.85) : Color.white.opacity(0.10),
              in: Circle()
            )
            .overlay(Circle().strokeBorder(Color.white.opacity(0.20), lineWidth: 0.7))

          if store.latestUpdate?.isUpdateAvailable == true && !store.showSettings {
            Circle()
              .fill(Color.orange)
              .frame(width: 6.5, height: 6.5)
              .offset(x: 1, y: -1)
          }
        }
      }
      .buttonStyle(BouncyButtonStyle())
      .focusEffectDisabled()
      .help(store.t("ตั้งค่า OCQuota", "OCQuota Settings"))
    }
  }

  private var statusBadge: some View {
    let isBlack = store.popoverTheme == .blackGlass
    let color: Color
    let text: String
    if snap.errorMessage != nil {
      color = .red
      text = store.t("ออฟไลน์", "Offline")
    } else {
      switch snap.sessionStatus {
      case .active:
        color = isBlack ? Color.white.opacity(0.90) : .green
        text = store.t("กำลังทำงาน", "Active")
      case .recent:
        color = isBlack ? Color.white.opacity(0.75) : .cyan
        text = store.selectedSessionID == nil ? store.t("ล่าสุด", "Recent") : store.t("เลือกเอง", "Manual")
      case .none:
        color = .secondary
        text = store.t("ว่าง", "Idle")
      }
    }

    return HStack(spacing: 4) {
      Circle()
        .fill(color)
        .frame(width: 5.5, height: 5.5)
      Text(text)
        .font(.system(size: 10.5, weight: .semibold, design: .rounded))
        .foregroundStyle(color)
        .lineLimit(1)
    }
    .fixedSize()
    .padding(.horizontal, 8)
    .padding(.vertical, 3)
    .background(Color.white.opacity(isBlack ? 0.08 : 0.14), in: Capsule())
    .overlay(Capsule().strokeBorder(Color.white.opacity(isBlack ? 0.14 : 0.24), lineWidth: 0.7))
  }

  private func errorCard(_ message: String) -> some View {
    VStack(alignment: .leading, spacing: 4) {
      Label(store.t("ไม่สามารถดึงข้อมูลจาก OpenCode ได้", "Cannot reach OpenCode"), systemImage: "exclamationmark.triangle.fill")
        .font(.caption.weight(.semibold))
        .foregroundStyle(.red)
      Text(message)
        .font(.caption2)
        .foregroundStyle(.secondary)
        .fixedSize(horizontal: false, vertical: true)
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .padding(10)
    .background(Color.red.opacity(0.1), in: RoundedRectangle(cornerRadius: 8))
  }

  // MARK: - Tab 1: OpenCode

  private var openCodeTabContent: some View {
    VStack(alignment: .leading, spacing: 10) {
      contextSection
      quotaSection
      if let daily = snap.dailyUsage {
        dailySection(daily)
      }
    }
  }

  private var contextSection: some View {
    VStack(alignment: .leading, spacing: 8) {
      HStack(alignment: .center) {
        Text("Context Token")
          .font(.caption.weight(.semibold))
          .foregroundStyle(.secondary)
        Spacer()
        if !snap.modelName.isEmpty {
          Text(snap.providerName.isEmpty ? snap.modelName : "\(snap.modelName) · \(snap.providerName)")
            .font(.caption2)
            .foregroundStyle(.secondary)
            .lineLimit(1)
        }
      }

      if snap.availableSessions.count > 1 {
        sessionSwitcherRow
      } else if !snap.sessionName.isEmpty {
        Text(snap.sessionName)
          .font(.subheadline.weight(.medium))
          .lineLimit(1)
          .truncationMode(.tail)
      }

      if snap.limit > 0 {
        HStack(alignment: .firstTextBaseline) {
          VStack(alignment: .leading, spacing: 2) {
            Text(store.t("เหลือใช้ได้", "Remaining"))
              .font(.caption2)
              .foregroundStyle(.secondary)
            HStack(alignment: .firstTextBaseline, spacing: 4) {
              Text(ContextMath.grouped(snap.remaining))
                .font(.title2.bold())
                .foregroundStyle(levelColor(snap.level))
                .monospacedDigit()
              Text("tokens")
                .font(.caption)
                .foregroundStyle(.secondary)
            }
          }
          Spacer()
          Text("\(snap.remainingPercent)%")
            .font(.title3.bold())
            .foregroundStyle(levelColor(snap.level))
            .monospacedDigit()
        }

        progressBar(
          ratio: Double(snap.used) / Double(max(1, snap.limit)),
          tint: levelColor(snap.level)
        )

        HStack {
          Text("\(store.t("ใช้ไป", "Used")) \(ContextMath.grouped(snap.used)) / \(ContextMath.grouped(snap.limit))")
            .font(.caption)
            .foregroundStyle(.secondary)
            .monospacedDigit()
          Spacer()
          Text("\(store.t("ใช้ไป", "Used")) \(max(0, 100 - snap.remainingPercent))%")
            .font(.caption2)
            .foregroundStyle(.secondary)
            .monospacedDigit()
        }

        if let tokens = snap.lastTokens {
          HStack(spacing: 6) {
            tokenChip("In", tokens.input)
            tokenChip("Cache", tokens.cache.read + tokens.cache.write)
            tokenChip("Out", tokens.output)
            if tokens.reasoning > 0 {
              tokenChip("Reason", tokens.reasoning)
            }
          }
        }

        HStack(spacing: 8) {
          if let total = snap.sessionTotalTokens, total.totalTokens > 0 {
            Text("\(store.t("สะสมทั้ง session:", "Session total:")) \(ContextMath.compactCount(total.totalTokens))")
              .font(.caption2)
              .foregroundStyle(.secondary)
              .monospacedDigit()
          }
          if let tokens = snap.lastTokens, let cacheHit = ContextMath.cacheHitPercent(tokens: tokens), cacheHit > 0 {
            let isBlack = store.popoverTheme == .blackGlass
            Text("Cache Hit \(cacheHit)%")
              .font(.caption2.weight(.medium))
              .foregroundStyle(isBlack ? Color.white.opacity(0.80) : .mint)
              .padding(.horizontal, 5)
              .padding(.vertical, 1)
              .background((isBlack ? Color.white : Color.mint).opacity(0.12), in: Capsule())
              .monospacedDigit()
          }
        }

        // Burn Rate & Live Response Timer row
        if snap.burnRate != nil || store.isAIResponding || store.lastResponseDuration != nil {
          HStack(spacing: 6) {
            if let burn = snap.burnRate {
              let isBlack = store.popoverTheme == .blackGlass
              HStack(spacing: 3) {
                Image(systemName: "flame.fill")
                  .font(.system(size: 8.5))
                Text(
                  store.t(
                    "เหลืออีก ~\(burn.estimatedTurnsRemaining) รอบ (~\(ContextMath.compactCount(burn.avgTokensPerTurn))/รอบ)",
                    "~\(burn.estimatedTurnsRemaining) turns left (~\(ContextMath.compactCount(burn.avgTokensPerTurn))/turn)"
                  )
                )
              }
              .font(.caption2.weight(.medium))
              .foregroundStyle(isBlack ? Color.white.opacity(0.78) : .cyan)
              .padding(.horizontal, 6)
              .padding(.vertical, 2)
              .background((isBlack ? Color.white : Color.cyan).opacity(0.10), in: Capsule())
              .monospacedDigit()
            }

            Spacer(minLength: 2)

            if store.isAIResponding {
              Text(String(format: "⚡ %.1fs", store.liveResponseElapsed))
                .font(.caption2.weight(.semibold))
                .foregroundStyle(store.popoverTheme == .blackGlass ? .white : .yellow)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(Color.white.opacity(0.12), in: Capsule())
                .monospacedDigit()
            } else if let dur = store.lastResponseDuration {
              let tpsText: String = {
                if let tps = store.lastResponseTokensPerSec, tps >= 1 {
                  return String(format: "⚡ %.1fs · %.0f t/s", dur, tps)
                }
                return String(format: "⚡ %.1fs", dur)
              }()
              Text(tpsText)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .monospacedDigit()
            }
          }
        }

        HStack(spacing: 4) {
          Image(systemName: "arrow.counterclockwise")
            .font(.caption2)
            .foregroundStyle(.secondary)
          Text("Reset: \(store.t(snap.contextResetHint, "Start new session or run /compact"))")
            .font(.caption2)
            .foregroundStyle(.secondary)
            .lineLimit(1)
          Spacer(minLength: 4)
          Button(store.copiedCompact ? store.t("คัดลอกแล้ว ✓", "Copied ✓") : "Copy /compact") {
            store.copyCompactCommand()
          }
          .buttonStyle(.bordered)
          .controlSize(.mini)
        }
      } else {
        Text(snap.detail)
          .font(.subheadline)
          .foregroundStyle(.secondary)
      }
    }
    .padding(11)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(glassSurfaceBackground(cornerRadius: 14))
  }

  private var sessionSwitcherRow: some View {
    Menu {
      Button {
        store.selectSession(nil)
      } label: {
        Label(
          store.t("อัตโนมัติ (ตาม Desktop / CLI ล่าสุด)", "Auto (Follow Desktop / CLI)"),
          systemImage: store.selectedSessionID == nil ? "checkmark" : "sparkles"
        )
      }
      Divider()
      ForEach(snap.availableSessions) { item in
        Button {
          store.selectSession(item.id)
        } label: {
          let activeMark = item.isActive ? "● " : ""
          let suffix = "\(item.modelID) · \(ContextMath.compactCount(item.totalTokens))"
          if snap.sessionID == item.id && store.selectedSessionID != nil {
            Label("\(activeMark)\(item.title) (\(suffix))", systemImage: "checkmark")
          } else {
            Text("\(activeMark)\(item.title) (\(suffix))")
          }
        }
      }
    } label: {
      HStack(spacing: 6) {
        Text(snap.sessionName.isEmpty ? store.t("เลือก Session", "Select Session") : snap.sessionName)
          .font(.subheadline.weight(.medium))
          .lineLimit(1)
          .truncationMode(.tail)
        Spacer()
        Image(systemName: "chevron.up.chevron.down")
          .font(.caption2)
          .foregroundStyle(.secondary)
      }
      .padding(.horizontal, 8)
      .padding(.vertical, 5)
      .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 6))
    }
    .menuStyle(.borderlessButton)
  }

  private var quotaSection: some View {
    VStack(alignment: .leading, spacing: 8) {
      HStack {
        Text(store.t("โควต้า & เวลารีเซ็ต", "Quota & Reset"))
          .font(.caption.weight(.semibold))
          .foregroundStyle(.secondary)
        Spacer()
        if snap.quotaMeters.isEmpty {
          Text(store.t("ยังไม่เชื่อมต่อบัญชี", "Not linked"))
            .font(.caption2)
            .foregroundStyle(.secondary)
        }
      }

      if snap.quotaMeters.isEmpty {
        Text(store.t("ยังไม่ได้ล็อกอิน OpenCode Go / Console (กำลังใช้โมเดลฟรีหรือ API Key)", "OpenCode Go / Console not signed in (using free models or API keys)"))
          .font(.caption2)
          .foregroundStyle(.secondary)
          .fixedSize(horizontal: false, vertical: true)
      } else {
        ForEach(snap.quotaMeters) { meter in
          VStack(alignment: .leading, spacing: 4) {
            HStack {
              Text(meter.label)
                .font(.caption.weight(.semibold))
              Spacer()
              Text(meter.remainingText)
                .font(.caption.weight(.medium))
                .foregroundStyle(quotaColor(remainingPercent: meter.remainingPercent, limited: meter.limited))
                .monospacedDigit()
            }
            progressBar(
              ratio: Double(meter.usedPercent) / 100.0,
              tint: quotaColor(remainingPercent: meter.remainingPercent, limited: meter.limited)
            )
            HStack(spacing: 4) {
              Image(systemName: "clock.arrow.circlepath")
                .font(.caption2)
                .foregroundStyle(.secondary)
              Text("\(store.t("รีเซ็ต:", "Resets:")) \(meter.resetText)")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .monospacedDigit()
            }
          }
          if meter.id != snap.quotaMeters.last?.id {
            Divider().opacity(0.5)
          }
        }
      }
    }
    .padding(11)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(glassSurfaceBackground(cornerRadius: 14))
  }

  private func dailySection(_ daily: DailyUsageDisplay) -> some View {
    let budget = store.budgetStatus
    return VStack(alignment: .leading, spacing: 6) {
      HStack {
        Text(store.t("การใช้งานวันนี้", "Today's Usage"))
          .font(.caption.weight(.semibold))
          .foregroundStyle(.secondary)
        Spacer()
        Text("\(ContextMath.compactCount(daily.tokens.totalTokens)) tokens")
          .font(.caption.weight(.semibold))
          .monospacedDigit()
      }

      Text("\(daily.prompts) prompts · \(daily.steps) steps · \(daily.sessions) sessions")
        .font(.caption2)
        .foregroundStyle(.secondary)
        .monospacedDigit()

      HStack(spacing: 6) {
        tokenChip("In", daily.tokens.input)
        tokenChip("Out", daily.tokens.output)
        tokenChip("Cache", daily.tokens.cache.read + daily.tokens.cache.write)
      }

      if budget.level != .disabled || store.monthlySpendUSD > 0 {
        Divider().opacity(0.4)
        VStack(alignment: .leading, spacing: 4) {
          HStack {
            Text(store.t("ค่าใช้จ่ายเดือนนี้", "Monthly Spend"))
              .font(.caption2.weight(.medium))
              .foregroundStyle(.secondary)
            Spacer()
            if budget.level != .disabled {
              Text(String(format: "$%.2f / $%.0f (%d%%)", budget.spentUSD, budget.limitUSD, budget.usedPercent))
                .font(.caption2.weight(.semibold))
                .foregroundStyle(budgetColor(budget.level))
                .monospacedDigit()
            } else {
              Text(String(format: "$%.2f", store.monthlySpendUSD))
                .font(.caption2.weight(.semibold))
                .monospacedDigit()
            }
          }
          if budget.level != .disabled {
            progressBar(
              ratio: Double(min(100, budget.usedPercent)) / 100.0,
              tint: budgetColor(budget.level)
            )
          }
        }
      }

      if !daily.models.isEmpty {
        Divider().opacity(0.4)
        VStack(alignment: .leading, spacing: 4) {
          ForEach(daily.models.prefix(4)) { row in
            HStack {
              Text(row.modelID)
                .font(.caption2.weight(.medium))
                .lineLimit(1)
              Spacer()
              Text("\(row.steps) steps · \(ContextMath.compactCount(row.totalTokens))")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .monospacedDigit()
            }
          }
        }
      }

      if !daily.weeklyActivity.isEmpty {
        Divider().opacity(0.4)
        weeklyBarChart(daily.weeklyActivity)
      }

      HStack(spacing: 4) {
        Image(systemName: "clock.arrow.circlepath")
          .font(.caption2)
          .foregroundStyle(.secondary)
        Text("\(store.t("รีเซ็ตรอบวัน (00:00):", "Daily reset (00:00):")) \(daily.resetText)")
          .font(.caption2)
          .foregroundStyle(.secondary)
          .monospacedDigit()
      }
    }
    .padding(11)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(glassSurfaceBackground(cornerRadius: 14))
  }

  private func weeklyBarChart(_ points: [DailyActivityPoint]) -> some View {
    let maxSteps = max(1, points.map(\.steps).max() ?? 1)
    let total7d = points.reduce(0) { $0 + $1.steps }
    let isBlack = store.popoverTheme == .blackGlass

    return VStack(alignment: .leading, spacing: 5) {
      HStack {
        Text(store.t("กิจกรรม 7 วันล่าสุด", "Last 7 Days Activity"))
          .font(.caption2.weight(.medium))
          .foregroundStyle(.secondary)
        Spacer()
        Text("\(total7d) steps")
          .font(.caption2)
          .foregroundStyle(.secondary)
          .monospacedDigit()
      }

      HStack(alignment: .bottom, spacing: 6) {
        ForEach(points) { pt in
          let ratio = Double(pt.steps) / Double(maxSteps)
          let barHeight = pt.steps > 0 ? max(5.0, ratio * 34.0) : 3.0
          VStack(spacing: 3) {
            if pt.steps > 0 {
              Text("\(pt.steps)")
                .font(.system(size: 8.5, weight: pt.isToday ? .bold : .regular))
                .foregroundStyle(pt.isToday ? (isBlack ? .white : .green) : .secondary)
                .monospacedDigit()
            } else {
              Text(" ")
                .font(.system(size: 8.5))
            }

            RoundedRectangle(cornerRadius: 3, style: .continuous)
              .fill(
                pt.isToday
                  ? (isBlack ? Color.white.opacity(0.90) : Color.green.opacity(0.9))
                  : (pt.steps > 0
                      ? (isBlack ? Color.white.opacity(0.42) : Color.blue.opacity(0.65))
                      : Color.primary.opacity(0.12))
              )
              .frame(height: barHeight)

            Text(pt.shortLabel)
              .font(.system(size: 9, weight: pt.isToday ? .bold : .regular))
              .foregroundStyle(pt.isToday ? .primary : .secondary)
          }
          .frame(maxWidth: .infinity)
        }
      }
      .frame(height: 58, alignment: .bottom)
    }
  }

  // MARK: - Tab 2: Providers

  private var providersTabContent: some View {
    VStack(alignment: .leading, spacing: 8) {
      if snap.providers.isEmpty {
        Text(store.t("กำลังโหลดข้อมูล Providers…", "Loading providers…"))
          .font(.caption)
          .foregroundStyle(.secondary)
          .padding(10)
      } else {
        ForEach(snap.providers) { provider in
          VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .center) {
              Text(provider.name)
                .font(.subheadline.weight(.semibold))
              Spacer()
              smallBadge(provider.statusBadge, active: provider.isOnline)
            }

            Text(provider.primaryMetric)
              .font(.caption.weight(.medium))
              .fixedSize(horizontal: false, vertical: true)
              .monospacedDigit()

            if let pct = provider.progressRemainingPercent {
              progressBar(
                ratio: Double(pct) / 100.0,
                tint: quotaColor(remainingPercent: pct, limited: pct == 0)
              )
            }

            if let secondary = provider.secondaryMetric {
              Text(secondary)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
                .monospacedDigit()
            }

            if let reset = provider.resetText {
              HStack(spacing: 4) {
                Image(systemName: "clock.arrow.circlepath")
                  .font(.caption2)
                  .foregroundStyle(.secondary)
                Text(reset)
                  .font(.caption2)
                  .foregroundStyle(.secondary)
                  .fixedSize(horizontal: false, vertical: true)
                  .monospacedDigit()
              }
            }

            if let urlStr = provider.dashboardURL {
              HStack {
                Spacer()
                Button(store.t("เปิด Dashboard ↗", "Open Dashboard ↗")) {
                  openURL(urlStr)
                }
                .buttonStyle(.link)
                .font(.caption2)
              }
            }
          }
          .padding(10)
          .frame(maxWidth: .infinity, alignment: .leading)
          .background(glassSurfaceBackground(cornerRadius: 12))
        }
      }
    }
  }

  // MARK: - Tab 3: Other AI Tools on Mac

  private var otherToolsTabContent: some View {
    VStack(alignment: .leading, spacing: 8) {
      antigravityTrackerCard

      let remainingTools = snap.externalTools.filter { $0.id != "antigravity" }
      if remainingTools.isEmpty && !snap.antigravityActivity.isInstalled && !snap.antigravityActivity.isRunning {
        Text(store.t("ไม่พบแอป AI อื่นที่ติดตั้งในเครื่อง", "No other AI tools detected on this Mac"))
          .font(.caption)
          .foregroundStyle(.secondary)
          .padding(10)
      } else {
        ForEach(remainingTools) { tool in
          VStack(alignment: .leading, spacing: 5) {
            HStack(alignment: .center) {
              Text(tool.name)
                .font(.subheadline.weight(.semibold))
              Spacer()
              smallBadge(tool.statusBadge, active: tool.isRunning)
            }

            Text(tool.detail)
              .font(.caption2)
              .foregroundStyle(.secondary)
              .fixedSize(horizontal: false, vertical: true)

            if let urlStr = tool.dashboardURL {
              HStack {
                Spacer()
                Button("\(tool.dashboardLabel ?? store.t("เปิดหน้าเว็บ", "Open Web")) ↗") {
                  openURL(urlStr)
                }
                .buttonStyle(.link)
                .font(.caption2)
              }
            }
          }
          .padding(10)
          .frame(maxWidth: .infinity, alignment: .leading)
          .background(glassSurfaceBackground(cornerRadius: 12))
        }
      }
    }
  }

  private var antigravityTrackerCard: some View {
    let ag = snap.antigravityActivity
    let status = store.agStatus
    let est = store.agQuotaEstimate
    let isBlack = store.popoverTheme == .blackGlass
    let accent: Color = status.isResetDue
      ? (isBlack ? .white : .green)
      : (status.resetAt != nil ? (isBlack ? Color.white.opacity(0.85) : .indigo) : .secondary)

    return VStack(alignment: .leading, spacing: 8) {
      HStack(alignment: .center) {
        Text("Antigravity")
          .font(.subheadline.weight(.semibold))
        smallBadge(
          ag.isRunning
            ? store.t("กำลังเปิดอยู่", "Running")
            : (ag.isInstalled ? store.t("ติดตั้งแล้ว", "Installed") : store.t("ไม่พบแอป", "Not found")),
          active: ag.isRunning
        )
        Spacer()
        Button(store.t("คู่มือโมเดล", "Guide")) {
          store.toggleAGGuide()
        }
        .buttonStyle(.link)
        .font(.caption2)
        if ag.isInstalled {
          Button(store.t("เปิดแอป ↗", "Open ↗")) {
            store.openAntigravityApp()
          }
          .buttonStyle(.link)
          .font(.caption2)
        }
      }

      HStack(spacing: 8) {
        Menu {
          ForEach(UsageStore.antigravityModelOptions, id: \.self) { model in
            Button {
              store.setAntigravityModel(model)
            } label: {
              if store.agSelectedModel == model {
                Label(model, systemImage: "checkmark")
              } else {
                Text(model)
              }
            }
          }
        } label: {
          HStack(spacing: 4) {
            Image(systemName: "sparkles")
              .font(.caption2)
              .foregroundStyle(isBlack ? Color.white.opacity(0.75) : .indigo)
            Text(store.agSelectedModel)
              .font(.caption2.weight(.medium))
              .lineLimit(1)
            Image(systemName: "chevron.up.chevron.down")
              .font(.system(size: 8))
              .foregroundStyle(.secondary)
          }
          .padding(.horizontal, 7)
          .padding(.vertical, 3)
          .background((isBlack ? Color.white : Color.indigo).opacity(0.12), in: RoundedRectangle(cornerRadius: 6))
        }
        .menuStyle(.borderlessButton)

        Spacer()

        Menu {
          Button(store.t("คำนวณอัตโนมัติ (Auto)", "Auto-estimate from logs")) {
            store.setAntigravityManualPercent(nil)
          }
          Divider()
          ForEach([100, 75, 50, 25, 10, 0], id: \.self) { pct in
            Button(store.t("Calibrate เป็น \(pct)%", "Calibrate to \(pct)%")) {
              store.setAntigravityManualPercent(pct)
            }
          }
          Divider()
          ForEach(UsageStore.agQuotaReferencePresets, id: \.self) { ref in
            Button {
              store.setAntigravityQuotaReferenceTurns(ref)
            } label: {
              let txt = store.t("เกณฑ์โควต้า: \(ref) รอบ / 5 ชม.", "Quota ref: \(ref) turns / 5h")
              if store.agQuotaReferenceTurns == ref {
                Label(txt, systemImage: "checkmark")
              } else {
                Text(txt)
              }
            }
          }
        } label: {
          HStack(spacing: 3) {
            Text(
              est.isCalibrated
                ? store.t("เหลือ \(store.agPercentDisplayShort)", "\(store.agPercentDisplayShort) left")
                : store.t("อัตโนมัติ \(store.agPercentDisplayShort)", "Auto \(store.agPercentDisplayShort)")
            )
            .font(.caption2.weight(.semibold))
            .foregroundStyle(quotaColor(remainingPercent: est.percent, limited: est.percent == 0))
            .monospacedDigit()
            Image(systemName: "chevron.down")
              .font(.system(size: 8))
              .foregroundStyle(.secondary)
          }
          .padding(.horizontal, 7)
          .padding(.vertical, 3)
          .background(Color.primary.opacity(0.07), in: RoundedRectangle(cornerRadius: 6))
        }
        .menuStyle(.borderlessButton)
      }

      VStack(alignment: .leading, spacing: 5) {
        HStack {
          Text(status.source.label)
            .font(.caption2)
            .foregroundStyle(.secondary)
          Spacer()
          if ag.turnsInWindow > 0 || ag.sessionsInWindow > 0 {
            Text(
              store.t(
                "\(ag.turnsInWindow)/\(est.referenceTurns) รอบ · \(ag.sessionsInWindow) แชท",
                "\(ag.turnsInWindow)/\(est.referenceTurns) turns · \(ag.sessionsInWindow) chats"
              )
            )
            .font(.caption2)
            .foregroundStyle(.secondary)
            .monospacedDigit()
          }
        }

        HStack(spacing: 5) {
          Image(systemName: status.isResetDue ? "checkmark.circle.fill" : "clock.arrow.circlepath")
            .font(.caption)
            .foregroundStyle(accent)
          Text(status.resetText)
            .font(.caption.weight(.semibold))
            .foregroundStyle(status.isResetDue ? (isBlack ? .white : .green) : .primary)
            .monospacedDigit()
            .fixedSize(horizontal: false, vertical: true)
        }

        progressBar(
          ratio: Double(est.percent) / 100.0,
          tint: quotaColor(remainingPercent: est.percent, limited: est.percent == 0)
        )
      }

      HStack(spacing: 6) {
        Button(store.t("เริ่ม 5 ชม.", "Start 5h")) {
          store.startAntigravity5hWindow()
        }
        .buttonStyle(.bordered)
        .controlSize(.mini)

        DatePicker("", selection: $store.agPickerDate, displayedComponents: [.hourAndMinute])
          .labelsHidden()
          .datePickerStyle(.compact)
          .controlSize(.mini)
          .frame(width: 68)

        Button(store.t("ตั้งเวลา", "Set")) {
          store.applyAntigravityPickerTime()
        }
        .buttonStyle(.bordered)
        .controlSize(.mini)

        if store.agManualResetAt != nil {
          Button(store.t("ออโต้", "Auto")) {
            store.resetAntigravityToAuto()
          }
          .buttonStyle(.plain)
          .font(.caption2)
          .foregroundStyle(.secondary)
        }
      }

      Toggle(isOn: $store.agNotifyOnReset) {
        Text(store.t("แจ้งเตือนเมื่อถึงเวลารีเซ็ต", "Notify when reset is due"))
          .font(.caption2)
          .foregroundStyle(.secondary)
      }
      .toggleStyle(.checkbox)
      .controlSize(.mini)
      .onChange(of: store.agNotifyOnReset) { _, newValue in
        store.persistAntigravityNotify(newValue)
      }
    }
    .padding(10)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(glassSurfaceBackground(cornerRadius: 12))
  }

  // MARK: - Footer

  private var footerSection: some View {
    HStack(spacing: 6) {
      Button {
        store.refresh(force: true, forceModels: true)
      } label: {
        HStack(spacing: 4) {
          Image(systemName: "arrow.clockwise")
            .font(.system(size: 10, weight: .semibold))
          Text("Refresh")
            .font(.system(size: 11, weight: .medium, design: .rounded))
        }
        .fixedSize()
        .padding(.horizontal, 9)
        .padding(.vertical, 5)
        .background(glassPillBackground)
      }
      .buttonStyle(BouncyButtonStyle())
      .focusEffectDisabled()
      .disabled(store.isRefreshing)
      .keyboardShortcut("r")

      Button {
        store.toggleAGGuide()
      } label: {
        HStack(spacing: 4) {
          Image(systemName: store.showAGGuide ? "book.fill" : "book.closed")
            .font(.system(size: 10, weight: .semibold))
          Text(store.t("คู่มือ AG", "AG Guide"))
            .font(.system(size: 11, weight: .medium, design: .rounded))
        }
        .foregroundStyle(store.showAGGuide ? .white : .primary)
        .fixedSize()
        .padding(.horizontal, 9)
        .padding(.vertical, 5)
        .background(
          Group {
            if store.showAGGuide {
              Capsule()
                .fill(Color.white.opacity(0.20))
                .overlay(Capsule().strokeBorder(Color.white.opacity(0.30), lineWidth: 0.75))
            } else {
              glassPillBackground
            }
          }
        )
      }
      .buttonStyle(BouncyButtonStyle())
      .focusEffectDisabled()
      .help(store.t("เปิดคู่มือเปรียบเทียบโมเดล Antigravity", "Open Antigravity Model Guide"))

      Menu {
        Button("OpenCode Console") { openURL(snap.consoleURL) }
        Button("OpenRouter Credits") { openURL("https://openrouter.ai/settings/credits") }
        Button("Google AI Studio Usage") { openURL("https://aistudio.google.com/usage") }
        Button("Claude Usage") { openURL("https://claude.ai/settings/usage") }
        Button("Codex Usage") { openURL("https://chatgpt.com/codex/settings/usage") }
        Button("DeepSeek Platform") { openURL("https://platform.deepseek.com/usage") }
        Divider()
        Button("Export CSV…") { store.exportUsageReport(format: .csv) }
        Button("Export JSON…") { store.exportUsageReport(format: .json) }
        Divider()
        Button(store.t("เปิดหน้าตั้งค่า (Settings)", "Open Settings")) {
          if !store.showSettings { store.toggleSettings() }
        }
        Button(store.t("รีสตาร์ทแอป OCQuota", "Restart OCQuota")) {
          store.restartApp()
        }
      } label: {
        HStack(spacing: 4) {
          Image(systemName: "safari")
            .font(.system(size: 10, weight: .semibold))
          Text("Consoles")
            .font(.system(size: 11, weight: .medium, design: .rounded))
        }
        .fixedSize()
        .padding(.horizontal, 9)
        .padding(.vertical, 5)
        .background(glassPillBackground)
      }
      .menuStyle(.borderlessButton)
      .fixedSize()
      .focusEffectDisabled()

      Spacer(minLength: 4)

      Button("Restart") {
        store.restartApp()
      }
      .buttonStyle(BouncyButtonStyle())
      .focusEffectDisabled()
      .font(.system(size: 11, weight: .medium, design: .rounded))
      .foregroundStyle(.secondary)
      .fixedSize()
      .help(store.t("รีสตาร์ทแอป OCQuota ใหม่", "Restart OCQuota"))
      .keyboardShortcut("r", modifiers: [.command, .shift])

      Button("Quit") {
        NSApplication.shared.terminate(nil)
      }
      .buttonStyle(BouncyButtonStyle())
      .focusEffectDisabled()
      .font(.system(size: 11, weight: .medium, design: .rounded))
      .foregroundStyle(.secondary)
      .fixedSize()
      .keyboardShortcut("q")
    }
  }

  // MARK: - Glass Styling & Helpers

  private var glassPillBackground: some View {
    let isBlack = store.popoverTheme == .blackGlass
    return Capsule()
      .fill(
        LinearGradient(
          colors: isBlack
            ? [Color.white.opacity(0.09), Color.white.opacity(0.04)]
            : [Color.white.opacity(0.14), Color.white.opacity(0.06)],
          startPoint: .top,
          endPoint: .bottom
        )
      )
      .overlay(
        Capsule()
          .strokeBorder(Color.white.opacity(isBlack ? 0.12 : 0.20), lineWidth: 0.75)
      )
  }

  private func glassSurfaceBackground(cornerRadius: CGFloat = 14) -> some View {
    let isBlack = store.popoverTheme == .blackGlass
    return RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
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
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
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

  private func openURL(_ string: String) {
    if let url = URL(string: string) {
      NSWorkspace.shared.open(url)
    }
  }

  private func smallBadge(_ text: String, active: Bool) -> some View {
    let isBlack = store.popoverTheme == .blackGlass
    let color: Color = active ? (isBlack ? Color.white.opacity(0.88) : .green) : .secondary
    return HStack(spacing: 4) {
      Circle()
        .fill(color)
        .frame(width: 5, height: 5)
      Text(text)
        .font(.caption2.weight(.medium))
        .foregroundStyle(color)
    }
    .padding(.horizontal, 6)
    .padding(.vertical, 2)
    .background(color.opacity(0.14), in: Capsule())
  }

  private func tokenChip(_ label: String, _ count: Int) -> some View {
    HStack(spacing: 3) {
      Text(label)
        .foregroundStyle(.secondary)
      Text(ContextMath.compactCount(count))
        .fontWeight(.medium)
        .monospacedDigit()
    }
    .font(.caption2)
    .padding(.horizontal, 6)
    .padding(.vertical, 2)
    .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 4))
  }

  private func progressBar(ratio: Double, tint: Color) -> some View {
    let clamped = max(0.0, min(1.0, ratio))
    let isBlack = store.popoverTheme == .blackGlass
    return GeometryReader { geo in
      ZStack(alignment: .leading) {
        Capsule()
          .fill(Color.white.opacity(0.12))
        Capsule()
          .fill(
            LinearGradient(
              colors: [tint.opacity(0.85), tint],
              startPoint: .leading,
              endPoint: .trailing
            )
          )
          .frame(width: max(clamped > 0 ? 6 : 0, geo.size.width * clamped))
          .shadow(color: isBlack ? Color.clear : tint.opacity(0.55), radius: 4, x: 0, y: 0)
          .animation(.spring(response: 0.45, dampingFraction: 0.78), value: clamped)
      }
    }
    .frame(height: 6)
  }

  private func levelColor(_ level: UsageLevel) -> Color {
    if store.popoverTheme == .blackGlass {
      switch level {
      case .normal: return Color.white.opacity(0.94)
      case .warning: return Color.white.opacity(0.75)
      case .critical: return Color(red: 1.0, green: 0.42, blue: 0.42)
      }
    }
    switch level {
    case .normal: return .green
    case .warning: return .orange
    case .critical: return .red
    }
  }

  private func quotaColor(remainingPercent: Int, limited: Bool) -> Color {
    if store.popoverTheme == .blackGlass {
      if limited || remainingPercent < 10 { return Color(red: 1.0, green: 0.42, blue: 0.42) }
      return Color.white.opacity(0.90)
    }
    if limited || remainingPercent < 10 { return .red }
    if remainingPercent <= 30 { return .orange }
    return .green
  }

  private func budgetColor(_ level: BudgetAlertLevel) -> Color {
    switch level {
    case .exceeded100: return Color(red: 1.0, green: 0.42, blue: 0.42)
    case .warning80: return .orange
    case .ok, .disabled: return store.popoverTheme == .blackGlass ? Color.white.opacity(0.88) : .green
    }
  }

  private func timeString(_ date: Date) -> String {
    let formatter = DateFormatter()
    formatter.dateFormat = "HH:mm:ss"
    return formatter.string(from: date)
  }
}
