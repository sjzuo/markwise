#if os(macOS)
import SwiftUI
import MarkwiseCore

struct InspectorView: View {
    let document: MarkwiseDocument?

    @Environment(\.colorScheme) private var colorScheme

    private var palette: WorkbenchTheme.Palette {
        WorkbenchTheme.palette(for: colorScheme)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("检查器")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(palette.primaryInk)
                Spacer()
                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 12))
                    .foregroundStyle(palette.mutedInk)
            }
            .padding(.horizontal, 16)
            .padding(.top, 22)
            .padding(.bottom, 18)

            if let document {
                outlineSection(for: document)
                Divider().overlay(palette.divider)
                    .padding(.vertical, 16)
                statisticsSection(for: document)
            } else {
                Text("选择一篇文稿以查看大纲与统计信息。")
                    .font(.system(size: 12))
                    .foregroundStyle(palette.mutedInk)
                    .padding(.horizontal, 16)
            }

            Spacer(minLength: 0)
        }
        .frame(maxHeight: .infinity)
        .background(palette.inspector)
    }

    private func outlineSection(for document: MarkwiseDocument) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("文档大纲")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(palette.secondaryInk)
                .padding(.horizontal, 16)

            let headings = headingItems(in: document.body)
            if headings.isEmpty {
                Text("暂无标题")
                    .font(.system(size: 12))
                    .foregroundStyle(palette.mutedInk)
                    .padding(.horizontal, 16)
            } else {
                ForEach(headings.indices, id: \.self) { index in
                    let item = headings[index]
                    HStack(spacing: 8) {
                        Text("H\(item.level)")
                            .font(.system(size: 9, weight: .medium, design: .monospaced))
                            .foregroundStyle(palette.mutedInk)
                            .frame(width: 20, alignment: .leading)
                        Text(item.title)
                            .font(.system(size: 12))
                            .foregroundStyle(palette.primaryInk)
                            .lineLimit(1)
                    }
                    .padding(.leading, CGFloat(item.level - 1) * 8 + 16)
                    .padding(.trailing, 12)
                }
            }
        }
    }

    private func statisticsSection(for document: MarkwiseDocument) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("文档统计")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(palette.secondaryInk)
            statisticRow("字数", value: document.wordCount.formatted())
            statisticRow("行数", value: document.lineCount.formatted())
        }
        .padding(.horizontal, 16)
    }

    private func statisticRow(_ title: String, value: String) -> some View {
        HStack {
            Text(title)
                .foregroundStyle(palette.secondaryInk)
            Spacer()
            Text(value)
                .foregroundStyle(palette.primaryInk)
                .monospacedDigit()
        }
        .font(.system(size: 11))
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
