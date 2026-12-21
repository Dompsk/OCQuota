import AppKit
import SwiftUI

struct CodexModelGuideView: View {
  @ObservedObject var store: UsageStore

  var body: some View {
    VStack(alignment: .leading, spacing: 12) {
      family(["gpt-6.3-astra", "gpt-6.2-astra", "gpt-6-astra"], store.t("ออกแบบระบบ วิเคราะห์บั๊กซับซ้อน", "Architecture and complex debugging"), store.t("สูง", "High"))
      family(["gpt-6.2-sol", "gpt-6.1-sol", "gpt-6-sol"], store.t("เขียนโค้ดประจำวัน ปรับโค้ดหลายไฟล์", "Daily coding and multi-file refactors"), store.t("สมดุล", "Balanced"))
      family(["gpt-6.1-terra", "gpt-5.6-terra"], store.t("งานวิศวกรรมและงานเอเจนต์ระยะยาว", "Engineering and longer agent runs"), store.t("สมดุล", "Balanced"))
      family(["gpt-6-luna", "gpt-5.6-luna"], store.t("แก้ไขเล็กน้อยและตอบคำถาม", "Quick edits and Q&A"), store.t("ประหยัด", "Light"))
      family(["codex-auto-review"], store.t("รีวิวโค้ดและตรวจ diff", "Automated review and diff checks"), store.t("ตามขนาด diff", "Varies by diff"))
    }.padding(10)
  }

  private func family(_ ids: [String], _ guidance: String, _ tier: String) -> some View {
    VStack(alignment: .leading, spacing: 4) {
      HStack {
        Text(guidance).font(.caption.weight(.semibold))
        Spacer()
        Text(tier).font(.caption2).padding(4).background(.quaternary, in: Capsule())
      }
      ForEach(ids, id: \.self) { id in
        Button {
          NSPasteboard.general.clearContents()
          NSPasteboard.general.setString(id, forType: .string)
          store.codexCopiedModelID = id
        } label: {
          HStack {
            Text(id).monospaced()
            Spacer()
            Image(systemName: store.codexCopiedModelID == id ? "checkmark" : "doc.on.doc")
          }.contentShape(Rectangle())
        }.buttonStyle(.plain).font(.caption).help(store.t("คัดลอกชื่อโมเดล", "Copy model ID"))
      }
    }
  }
}
