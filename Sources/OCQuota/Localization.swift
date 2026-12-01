import Foundation

enum AppLanguage: String, CaseIterable, Identifiable {
  case th = "th"
  case en = "en"

  var id: String { rawValue }

  var shortLabel: String {
    switch self {
    case .th: return "ไทย"
    case .en: return "EN"
    }
  }
}

enum PopoverTab: String, CaseIterable, Identifiable {
  case opencode = "OpenCode"
  case providers = "Providers"
  case otherTools = "AI อื่นๆ"

  var id: String { rawValue }

  func label(for language: AppLanguage) -> String {
    switch (self, language) {
    case (.opencode, _): return "OpenCode"
    case (.providers, _): return "Providers"
    case (.otherTools, .th): return "AI อื่นๆ"
    case (.otherTools, .en): return "AI Tools"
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
  case full = "full"
  case compact = "compact"
  case withAntigravity = "withAntigravity"

  var id: String { rawValue }

  func label(for language: AppLanguage) -> String {
    switch (self, language) {
    case (.full, .th): return "แบบเต็ม (OC 956k · 91%)"
    case (.full, .en): return "Full (OC 956k · 91%)"
    case (.compact, .th): return "แบบสั้น (OC 91%)"
    case (.compact, .en): return "Compact (OC 91%)"
    case (.withAntigravity, .th): return "รวม Antigravity (OC 91% · AG)"
    case (.withAntigravity, .en): return "With Antigravity (OC 91% · AG)"
    }
  }
}

enum ExportFormat: String {
  case csv
  case json
}
