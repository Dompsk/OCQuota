import AppKit
import OCQuotaCore
import SwiftUI

struct QuotaPopoverView: View {
  @ObservedObject var store: UsageStore

  private var snap: UsageSnapshot { store.snapshot }

  var body: some View {
    let isCompactNow = store.menuDropdownCompact && !store.showSettings && !store.isGuideOpen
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
      } else if store.showOCGuide {
        ScrollView(.vertical, showsIndicators: false) {
          OpenCodeModelGuideView(store: store)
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
            .padding(.vertical, 8)
            .padding(.horizontal, 2)
            .contentShape(Rectangle())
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
        .contentShape(Rectangle())
        .focusEffectDisabled()
        .keyboardShortcut(tab == .opencode ? "1" : "2", modifiers: .command)
        .accessibilityLabel(Text(tab.label(for: store.language)))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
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

      if store.scanAntigravity {
        compactAntigravitySection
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
      }
      .padding(.horizontal, 2)
    }
  }

  private var compactAntigravitySection: some View {
    VStack(alignment: .leading, spacing: 6) {
      Button {
        store.toggleCompactAGDetail()
      } label: {
        HStack(spacing: 5) {
          Text("AG \(store.agPercentDisplayShort)")
            .font(.caption.weight(.medium))
            .foregroundStyle(.secondary)
            .monospacedDigit()
          Text(store.agStatus.resetText)
            .font(.caption2)
            .foregroundStyle(.secondary)
            .lineLimit(1)
            .truncationMode(.tail)
          Spacer()
          Image(systemName: store.compactShowAGDetail ? "chevron.up" : "chevron.down")
            .font(.caption2)
            .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .contentShape(Rectangle())
      }
      .buttonStyle(.plain)
      .accessibilityLabel(store.t("รายละเอียด Antigravity", "Antigravity details"))

      if store.compactShowAGDetail {
        VStack(alignment: .leading, spacing: 6) {
          HStack(spacing: 4) {
            Text(store.agSelectedModel)
              .font(.caption.weight(.semibold))
            if let model = snap.antigravityActivity.detectedModel, !model.isEmpty {
              Text("· \(model)")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
            }
            Spacer()
            Text("\(store.agQuotaEstimate.turnsUsedInWindow)/\(store.agQuotaEstimate.referenceTurns)")
              .font(.caption2)
              .foregroundStyle(.secondary)
              .monospacedDigit()
          }

          progressBar(
            ratio: Double(store.agQuotaEstimate.percent) / 100.0,
            tint: quotaColor(remainingPercent: store.agQuotaEstimate.percent, limited: store.agQuotaEstimate.percent == 0)
          )

          HStack(spacing: 6) {
            Button(store.t("เริ่มรอบ 5 ชม.", "Start 5h window")) {
              store.startAntigravity5hWindow()
            }
            .buttonStyle(.bordered)
            .controlSize(.mini)

            Button(store.t("ใช้เวลาอัตโนมัติ", "Auto")) {
              store.resetAntigravityToAuto()
            }
            .buttonStyle(.bordered)
            .controlSize(.mini)
            .disabled(store.agManualResetAt == nil)

            Button(store.t("เปิด Antigravity", "Open Antigravity")) {
              store.openAntigravityApp()
            }
            .buttonStyle(.bordered)
            .controlSize(.mini)
          }

          HStack(spacing: 6) {
            DatePicker(
              store.t("รีเซ็ตเวลา", "Reset time"),
              selection: $store.agPickerDate,
              displayedComponents: [.hourAndMinute]
            )
            .labelsHidden()
            .controlSize(.mini)

            Button(store.t("ตั้งเวลา", "Set time")) {
              store.applyAntigravityPickerTime()
            }
            .buttonStyle(.bordered)
            .controlSize(.mini)

            Spacer()

            Picker(store.t("รอบอ้างอิง", "Reference"), selection: $store.agQuotaReferenceTurns) {
              ForEach(UsageStore.agQuotaReferencePresets, id: \.self) { preset in
                Text("\(preset)").tag(preset)
              }
            }
            .labelsHidden()
            .pickerStyle(.menu)
            .controlSize(.mini)
            .onChange(of: store.agQuotaReferenceTurns) { _, newValue in
              store.setAntigravityQuotaReferenceTurns(newValue)
            }
          }

          HStack(spacing: 6) {
            Text(store.t("ตั้ง % คงเหลือเอง", "Set remaining %"))
              .font(.caption2)
              .foregroundStyle(.secondary)
            ForEach([100, 75, 50, 25], id: \.self) { pct in
              Button("\(pct)%") {
                store.setAntigravityManualPercent(pct)
              }
              .buttonStyle(.bordered)
              .controlSize(.mini)
              .disabled(store.agManualRemainingPercent == pct)
            }
            if store.agManualRemainingPercent != nil {
              Button(store.t("ล้าง", "Clear")) {
                store.setAntigravityManualPercent(nil)
              }
              .buttonStyle(.bordered)
              .controlSize(.mini)
            }
          }
        }
        .padding(10)
        .background(glassSurfaceBackground(cornerRadius: 12))
      }
    }
  }

  // MARK: - Header

  private var headerSection: some View {
    HStack(alignment: .center, spacing: 7) {
      if store.showSettings || store.isGuideOpen {
        Button {
          if store.showSettings {
            store.toggleSettings()
          } else if store.showOCGuide {
            store.toggleOCGuide()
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

        Text(
          store.showSettings
            ? store.t("ตั้งค่า", "Settings")
            : (store.showOCGuide ? store.t("คู่มือโมเดล OpenCode", "OpenCode Model Guide") : store.t("คู่มือ Antigravity", "Antigravity Guide"))
        )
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
      if !store.showSettings && !store.isGuideOpen {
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
        .accessibilityLabel(Text(store.menuDropdownCompact ? store.t("ขยายหน้าต่างเต็ม", "Expand view") : store.t("ย่อหน้าต่างให้กะทัดรัด", "Compact view")))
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
      .accessibilityLabel(Text(store.t("ตั้งค่า OCQuota", "OCQuota Settings")))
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
    VStack(alignment: .leading, spacing: 5) {
      Label(store.t("เชื่อมต่อ OpenCode ยังไม่ได้", "Cannot reach OpenCode"), systemImage: "exclamationmark.triangle.fill")
        .font(.caption.weight(.semibold))
        .foregroundStyle(.red)
      Text(store.t(
        "เปิดแอป OpenCode หรือรัน `opencode` ใน Terminal แล้วกด Refresh",
        "Launch OpenCode Desktop or run `opencode` in Terminal, then click Refresh."
      ))
      .font(.caption2)
      .foregroundStyle(.primary.opacity(0.82))
      .fixedSize(horizontal: false, vertical: true)
      Text(message)
        .font(.system(size: 9.5))
        .foregroundStyle(.secondary)
        .lineLimit(2)
        .fixedSize(horizontal: false, vertical: true)
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .padding(10)
    .background(Color.red.opacity(0.1), in: RoundedRectangle(cornerRadius: 10))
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

      CapabilityBadgeRow(
        profile: snap.modelCapabilities,
        language: store.language,
        includeImageGenerationNegative: false
      )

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
            if tokens.cache.read > 0 {
              Text("\(store.t("Cache ประหยัด", "Cache saved")) \(ContextMath.compactCount(tokens.cache.read))")
                .font(.caption2)
                .foregroundStyle(isBlack ? Color.white.opacity(0.68) : .secondary)
                .monospacedDigit()
            }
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
    VStack(alignment: .leading, spacing: 5) {
      if snap.availableSessions.count > 8 {
        TextField(store.t("ค้นหา session หรือโมเดล…", "Search sessions or models…"), text: $store.sessionSearchText)
          .textFieldStyle(.roundedBorder)
          .controlSize(.small)
          .accessibilityLabel(Text(store.t("ค้นหา session", "Search sessions")))
      }
      sessionSwitcherMenu
    }
  }

  private var filteredSessions: [SessionChoice] {
    // The search field is only shown with many sessions; never let a stale
    // query hide sessions when the field itself is not visible.
    guard snap.availableSessions.count > 8 else { return snap.availableSessions }
    let query = store.sessionSearchText.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !query.isEmpty else { return snap.availableSessions }
    return snap.availableSessions.filter {
      $0.title.localizedCaseInsensitiveContains(query) || $0.modelID.localizedCaseInsensitiveContains(query)
    }
  }

  private var sessionSwitcherMenu: some View {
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
      ForEach(filteredSessions) { item in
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
          if budget.level != .disabled, let projected = budget.projectedMonthEndUSD {
            Text(String(format: store.t("คาดการณ์สิ้นเดือน: $%.2f%@", "Projected month-end: $%.2f%@"), projected, projected > budget.limitUSD ? store.t(" (เกินงบ!)", " (over budget!)") : ""))
              .font(.caption2)
              .foregroundStyle(projected > budget.limitUSD ? budgetColor(.exceeded100) : .secondary)
              .monospacedDigit()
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

      if !store.historyPoints.isEmpty,
         store.historyPoints.contains(where: { $0.tokens > 0 || $0.steps > 0 }) {
        Divider().opacity(0.4)
        history30BarChart(store.historyPoints)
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

  private func history30BarChart(_ points: [HistoryChartPoint]) -> some View {
    let useTokens = points.contains { $0.tokens > 0 }
    let maxValue = max(1, (useTokens ? points.map(\.tokens).max() : points.map(\.steps).max()) ?? 1)
    let totalValue = points.reduce(0) { $0 + (useTokens ? $1.tokens : $1.steps) }
    let isBlack = store.popoverTheme == .blackGlass

    return VStack(alignment: .leading, spacing: 5) {
      HStack {
        Text(store.t("กิจกรรม 30 วันล่าสุด", "Last 30 Days"))
          .font(.caption2.weight(.medium))
          .foregroundStyle(.secondary)
        Spacer()
        Text("\(ContextMath.compactCount(totalValue)) \(useTokens ? "tokens" : "steps")")
          .font(.caption2)
          .foregroundStyle(.secondary)
          .monospacedDigit()
      }

      HStack(alignment: .bottom, spacing: 2) {
        ForEach(Array(points.enumerated()), id: \.element.id) { idx, pt in
          let value = useTokens ? pt.tokens : pt.steps
          let ratio = Double(value) / Double(maxValue)
          let barHeight = value > 0 ? max(4.0, ratio * 34.0) : 3.0
          let showLabel = idx % 5 == 4 || pt.isToday
          VStack(spacing: 3) {
            RoundedRectangle(cornerRadius: 2, style: .continuous)
              .fill(
                pt.isToday
                  ? (isBlack ? Color.white.opacity(0.90) : Color.green.opacity(0.9))
                  : (value > 0
                      ? (isBlack ? Color.white.opacity(0.42) : Color.blue.opacity(0.65))
                      : Color.primary.opacity(0.12))
              )
              .frame(height: barHeight)
            Text(showLabel ? pt.shortLabel : " ")
              .font(.system(size: 8, weight: pt.isToday ? .bold : .regular))
              .foregroundStyle(pt.isToday ? .primary : .secondary)
              .lineLimit(1)
          }
          .frame(maxWidth: .infinity)
          .help("\(pt.date): \(ContextMath.grouped(pt.tokens)) tokens · \(pt.steps) steps")
        }
      }
      .frame(height: 54, alignment: .bottom)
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

      if !snap.externalTools.isEmpty {
        Text(store.t("เครื่องมือในเครื่อง", "Local Tools"))
          .font(.caption.weight(.semibold))
          .foregroundStyle(.secondary)
          .padding(.top, 2)

        ForEach(snap.externalTools) { tool in
          VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .center) {
              Text(tool.name)
                .font(.subheadline.weight(.semibold))
              Spacer()
              smallBadge(tool.statusBadge, active: tool.isRunning)
            }

            Text(tool.detail)
              .font(.caption)
              .foregroundStyle(.secondary)
              .fixedSize(horizontal: false, vertical: true)
              .monospacedDigit()

            if let pct = tool.remainingPercent {
              progressBar(
                ratio: Double(pct) / 100.0,
                tint: quotaColor(remainingPercent: pct, limited: pct == 0)
              )
              Text(store.t("โควต้าเหลือ \(pct)%", "Quota left \(pct)%"))
                .font(.caption2.weight(.medium))
                .foregroundStyle(quotaColor(remainingPercent: pct, limited: pct == 0))
                .monospacedDigit()
            }

            if let urlStr = tool.dashboardURL {
              HStack {
                Spacer()
                Button(tool.dashboardLabel.map { store.t("เปิด \($0) ↗", "Open \($0) ↗") } ?? store.t("เปิด Dashboard ↗", "Open Dashboard ↗")) {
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

  // MARK: - Footer

  private var footerSection: some View {
    HStack(spacing: 5) {
      Button {
        store.refresh(force: true, forceModels: true)
      } label: {
        HStack(spacing: 3.5) {
          Image(systemName: "arrow.clockwise")
            .font(.system(size: 9.5, weight: .semibold))
          Text("Refresh")
            .font(.system(size: 10.5, weight: .medium, design: .rounded))
        }
        .fixedSize()
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background(glassPillBackground)
      }
      .buttonStyle(BouncyButtonStyle())
      .focusEffectDisabled()
      .disabled(store.isRefreshing)
      .keyboardShortcut("r")

      Menu {
        Button {
          store.toggleAGGuide()
        } label: {
          if store.showAGGuide {
            Label(store.t("คู่มือ Antigravity", "Antigravity Guide"), systemImage: "checkmark")
          } else {
            Text(store.t("คู่มือ Antigravity", "Antigravity Guide"))
          }
        }
        Button {
          store.toggleOCGuide()
        } label: {
          if store.showOCGuide {
            Label(store.t("คู่มือ OpenCode", "OpenCode Guide"), systemImage: "checkmark")
          } else {
            Text(store.t("คู่มือ OpenCode", "OpenCode Guide"))
          }
        }
      } label: {
        HStack(spacing: 3.5) {
          Image(systemName: store.isGuideOpen ? "book.fill" : "book.closed")
            .font(.system(size: 9.5, weight: .semibold))
          Text(store.t("คู่มือ", "Guides"))
            .font(.system(size: 10.5, weight: .medium, design: .rounded))
        }
        .foregroundStyle(store.isGuideOpen ? .white : .primary)
        .fixedSize()
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background(
          Group {
            if store.isGuideOpen {
              Capsule()
                .fill(Color.white.opacity(0.20))
                .overlay(Capsule().strokeBorder(Color.white.opacity(0.30), lineWidth: 0.75))
            } else {
              glassPillBackground
            }
          }
        )
      }
      .menuStyle(.borderlessButton)
      .fixedSize()
      .focusEffectDisabled()
      .help(store.t("เปิดคู่มือโมเดล Antigravity / OpenCode", "Open Antigravity / OpenCode Model Guides"))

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
        HStack(spacing: 3.5) {
          Image(systemName: "safari")
            .font(.system(size: 9.5, weight: .semibold))
          Text("Consoles")
            .font(.system(size: 10.5, weight: .medium, design: .rounded))
        }
        .fixedSize()
        .padding(.horizontal, 8)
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
