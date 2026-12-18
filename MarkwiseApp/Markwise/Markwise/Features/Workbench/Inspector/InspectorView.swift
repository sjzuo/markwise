#if os(macOS)
import SwiftUI
import MarkwiseCore

struct InspectorView: View {
    let document: MarkwiseDocument?
    let onClose: () -> Void

    @Environment(\.colorScheme) private var colorScheme

    private var palette: WorkbenchTheme.Palette {
        WorkbenchTheme.palette(for: colorScheme)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("检查器")
                    .font(WorkbenchTypography.ui(12, weight: .medium))
                    .foregroundStyle(palette.secondaryInk)
                Spacer()
                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .font(WorkbenchTypography.mono(11, weight: .medium))
                        .foregroundStyle(palette.mutedInk)
                        .frame(width: 24, height: 24)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help("收起检查器")
            }
            .padding(.horizontal, 16)
            .frame(height: 48)
            .overlay(alignment: .bottom) {
                Rectangle().fill(palette.divider).frame(height: 1)
            }

            if let document {
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        outlineSection(for: document)
                        sectionDivider
                        statisticsSection(for: document)
                        sectionDivider
                        appearanceSection
                    }
                    .padding(16)
                }
            } else {
                Text("选择一篇文稿以查看大纲与统计信息。")
                    .font(WorkbenchTypography.ui(12))
                    .foregroundStyle(palette.mutedInk)
                    .padding(16)
                Spacer(minLength: 0)
            }
        }
        .frame(maxHeight: .infinity)
        .background(palette.inspector)
    }

    private var sectionDivider: some View {
        Rectangle().fill(palette.divider).frame(height: 1)
    }

    private func outlineSection(for document: MarkwiseDocument) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionTitle("文档大纲")
            let headings = headingItems(in: document.body)
            if headings.isEmpty {
                Text("暂无标题")
                    .font(WorkbenchTypography.ui(12))
                    .foregroundStyle(palette.mutedInk)
            } else {
                ForEach(headings.indices, id: \.self) { index in
                    let item = headings[index]
                    HStack(spacing: 8) {
                        Text("H\(item.level)")
                            .font(WorkbenchTypography.mono(11, weight: .medium))
                            .foregroundStyle(palette.mutedInk)
                            .frame(width: 20, alignment: .leading)
                        Text(item.title)
                            .font(WorkbenchTypography.ui(12))
                            .foregroundStyle(palette.primaryInk)
                            .lineLimit(1)
                        Spacer(minLength: 0)
                    }
                    .padding(.leading, CGFloat(item.level - 1) * 8 + 8)
                    .padding(.trailing, 4)
                    .padding(.vertical, 4)
                    .background(
                        index == 0 ? palette.selection : .clear,
                        in: RoundedRectangle(cornerRadius: 4)
                    )
                }
            }
        }
    }

    private func statisticsSection(for document: MarkwiseDocument) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionTitle("文档统计")
            statisticRow("字数", value: document.wordCount.formatted())
            statisticRow("字符数", value: document.body.count.formatted())
            statisticRow("预计阅读", value: "\(max(1, (document.wordCount + 219) / 220)) 分钟")
            statisticRow("标题 / 表格", value: "\(headingItems(in: document.body).count) / \(tableCount(in: document.body))")
        }
    }

    private var appearanceSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle("外观设置")
            HStack {
                Text("画布主题")
                    .foregroundStyle(palette.secondaryInk)
                Spacer()
                Text(colorScheme == .dark ? "夜间" : "纯白")
                    .foregroundStyle(palette.primaryInk)
            }
            .font(WorkbenchTypography.ui(12))
            HStack {
                Text("正文字号")
                    .foregroundStyle(palette.secondaryInk)
                Spacer()
                Text("16 pt")
                    .foregroundStyle(palette.primaryInk)
                    .monospacedDigit()
            }
            .font(WorkbenchTypography.ui(12))
        }
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(WorkbenchTypography.ui(12, weight: .semibold))
            .foregroundStyle(palette.secondaryInk)
    }

    private func statisticRow(_ title: String, value: String) -> some View {
        HStack {
            Text(title).foregroundStyle(palette.secondaryInk)
            Spacer()
            Text(value).foregroundStyle(palette.primaryInk).monospacedDigit()
        }
        .font(WorkbenchTypography.ui(12))
        .padding(.vertical, 2)
    }

    private func tableCount(in text: String) -> Int {
        text.components(separatedBy: .newlines)
            .filter { $0.trimmingCharacters(in: .whitespaces).hasPrefix("|") && $0.contains("---") }
            .count
    }

    private func headingItems(in text: String) -> [HeadingItem] {
        text.components(separatedBy: .newlines).compactMap { line in
            let prefix = line.prefix { $0 == "#" }
            guard (1...6).contains(prefix.count),
                  line.dropFirst(prefix.count).first == " " else { return nil }
            let title = line.dropFirst(prefix.count + 1)
                .trimmingCharacters(in: .whitespacesAndNewlines)
            guard !title.isEmpty else { return nil }
            return HeadingItem(level: prefix.count, title: title)
        }
    }
}

private struct HeadingItem {
    let level: Int
    let title: String
}
#endif
