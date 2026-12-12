import OCQuotaCore
import SwiftUI

/// Small capability pills for a model (vision/PDF/audio/video/tools/reasoning/image generation),
/// derived from the live `/api/model` capability payload. Unknown models render nothing.
struct CapabilityBadgeRow: View {
  let profile: ModelCapabilityProfile?
  let language: AppLanguage
  /// When true, also show a muted "cannot generate images" pill. The guide uses
  /// this to answer the generation question directly; the popover keeps only positives.
  var includeImageGenerationNegative: Bool = false
  /// When set (compact view), show at most this many pills on one row plus a "+N" pill.
  var singleRowLimit: Int? = nil

  private struct Badge {
    let text: String
    let systemImage: String
    let active: Bool
  }

  private var badges: [Badge] {
    guard let profile else { return [] }
    let th = language == .th
    var result: [Badge] = []
    if profile.supportsImageInput {
      result.append(Badge(text: th ? "ใช้รูปได้" : "Vision", systemImage: "photo", active: true))
    }
    if profile.supportsPDFInput {
      result.append(Badge(text: "PDF", systemImage: "doc.richtext", active: true))
    }
    if profile.supportsAudioInput {
      result.append(Badge(text: th ? "เสียง" : "Audio", systemImage: "waveform", active: true))
    }
    if profile.supportsVideoInput {
      result.append(Badge(text: th ? "วิดีโอ" : "Video", systemImage: "film", active: true))
    }
    if profile.supportsTools {
      result.append(Badge(text: "Tools", systemImage: "wrench.and.screwdriver", active: true))
    }
    if profile.supportsReasoning {
      result.append(Badge(text: "Reasoning", systemImage: "brain.head.profile", active: true))
    }
    if profile.supportsImageOutput {
      result.append(Badge(text: th ? "สร้างภาพได้" : "Image gen", systemImage: "wand.and.stars", active: true))
    } else if includeImageGenerationNegative {
      result.append(Badge(text: th ? "สร้างภาพ: ไม่ได้" : "No image gen", systemImage: "wand.and.stars", active: false))
    }
    if let limit = singleRowLimit, result.count > limit {
      let overflow = result.count - limit
      result = Array(result.prefix(limit)) + [Badge(text: "+\(overflow)", systemImage: "ellipsis", active: false)]
    }
    return result
  }

  var body: some View {
    if !badges.isEmpty {
      if singleRowLimit != nil {
        HStack(spacing: 4) {
          ForEach(badges, id: \.text) { badge in
            badgePill(badge)
          }
        }
      } else {
        VStack(alignment: .leading, spacing: 4) {
          ForEach(Array(badges.chunked(into: 4).enumerated()), id: \.offset) { _, row in
            HStack(spacing: 4) {
              ForEach(row, id: \.text) { badge in
                badgePill(badge)
              }
            }
          }
        }
      }
    }
  }

  @ViewBuilder
  private func badgePill(_ badge: Badge) -> some View {
    HStack(spacing: 3) {
      Image(systemName: badge.systemImage)
        .font(.system(size: 8, weight: .semibold))
      Text(badge.text)
        .font(.system(size: 9, weight: .semibold))
    }
    .foregroundStyle(badge.active ? Color.primary.opacity(0.92) : Color.secondary)
    .padding(.horizontal, 6)
    .padding(.vertical, 2)
    .background(
      Capsule().fill(Color.primary.opacity(badge.active ? 0.12 : 0.05))
    )
    .overlay(
      Capsule().strokeBorder(Color.primary.opacity(badge.active ? 0.20 : 0.08), lineWidth: 0.6)
    )
  }
}

/// One-line "good for" summary derived from the capability profile.
struct CapabilitySuitabilityLine: View {
  let profile: ModelCapabilityProfile?
  let language: AppLanguage
  /// Compact view passes 1 so the line truncates instead of pushing the footer out.
  var lineLimit: Int? = nil

  var body: some View {
    if let profile {
      let tags = profile.suitableForTags(language: language.displayLanguage)
      if !tags.isEmpty {
        Text("\(language == .th ? "เหมาะกับ" : "Good for"): \(tags.joined(separator: " · "))")
          .font(.caption2)
          .foregroundStyle(.secondary)
          .lineLimit(lineLimit)
          .truncationMode(.tail)
          .fixedSize(horizontal: false, vertical: lineLimit == nil)
      }
    }
  }
}

private extension Array {
  func chunked(into size: Int) -> [[Element]] {
    stride(from: 0, to: count, by: size).map { Array(self[$0..<Swift.min($0 + size, count)]) }
  }
}
