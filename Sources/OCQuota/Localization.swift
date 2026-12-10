import Foundation
import OCQuotaCore

enum AppLanguage: String, CaseIterable, Identifiable {
  case th = "th"
  case en = "en"

  var id: String { rawValue }

  var displayLanguage: DisplayLanguage {
    self == .th ? .th : .en
  }

  var shortLabel: String {
    switch self {
    case .th: return "ไทย"
    case .en: return "EN"
    }
  }

  static var systemDefault: AppLanguage {
    if let preferred = Locale.preferredLanguages.first?.lowercased(), preferred.hasPrefix("th") {
      return .th
    }
    return .en
  }
}

enum PopoverTab: String, CaseIterable, Identifiable {
  case opencode = "OpenCode"
  case providers = "Providers"

  var id: String { rawValue }

  func label(for language: AppLanguage) -> String {
    switch (self, language) {
    case (.opencode, _): return "OpenCode"
    case (.providers, _): return "Providers"
    }
  }
}

enum PopoverGlassTheme: String, CaseIterable, Identifiable {
  case blackGlass = "blackGlass"
  case frostedGlass = "frostedGlass"

  var id: String { rawValue }

  func label(for language: AppLanguage) -> String {
    switch (self, language) {
    case (.blackGlass, .th): return "ดำกระจก (Black Glass)"
    case (.blackGlass, .en): return "Obsidian Black Glass"
    case (.frostedGlass, .th): return "กระจกฝ้า (Frosted)"
    case (.frostedGlass, .en): return "Frosted Glass"
    }
  }
}

enum MenuBarDisplayMode: String, CaseIterable, Identifiable {
  case percentOnly = "percentOnly"
  case compact = "compact"
  case full = "full"
  case agPercent = "agPercent"
  case providerPercent = "providerPercent"

  var id: String { rawValue }

  func label(for language: AppLanguage) -> String {
    switch (self, language) {
    case (.percentOnly, .th): return "สั้นสุด (78%)"
    case (.percentOnly, .en): return "Minimal (78%)"
    case (.compact, .th): return "แบบสั้น (OC 78%)"
    case (.compact, .en): return "Compact (OC 78%)"
    case (.full, .th): return "แบบเต็ม (OC 778k · 78%)"
    case (.full, .en): return "Full (OC 778k · 78%)"
    case (.agPercent, .th): return "Antigravity (AG ~85%)"
    case (.agPercent, .en): return "Antigravity (AG ~85%)"
    case (.providerPercent, .th): return "OpenRouter / Provider (OR 50%)"
    case (.providerPercent, .en): return "OpenRouter / provider (OR 50%)"
    }
  }
}

enum ExportFormat: String {
  case csv
  case json
}
