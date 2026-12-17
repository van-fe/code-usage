import SwiftUI

struct ReleaseNotesView: View {
    let version: String
    let close: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    note("calendar", "休息日不使用", "notes.weekends")
                    note("calendar.badge.plus", "休息日设置", "notes.calendar")
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(22)
                .textSelection(.enabled)
            }
            Divider()
            HStack {
                Text(verbatim: "CodeUsage \(version)").foregroundStyle(.secondary)
                Spacer()
                Button("关闭", action: close).keyboardShortcut(.defaultAction)
            }
            .padding(14)
        }
        .frame(width: 500, height: 270)
    }

    private func note(_ symbol: String, _ title: LocalizedStringKey, _ detail: LocalizedStringKey) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Image(systemName: symbol)
                .foregroundStyle(Color.accentColor)
                .frame(width: 22)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 5) {
                Text(title).font(.headline)
                Text(detail).lineSpacing(2).fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
