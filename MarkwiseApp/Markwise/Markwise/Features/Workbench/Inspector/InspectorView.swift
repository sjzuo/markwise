#if os(macOS)
import SwiftUI
import MarkwiseCore

struct InspectorView: View {
    let document: MarkwiseDocument?
    let onClose: () -> Void

    @Environment(\.colorScheme) private var colorScheme
    @State private var summary: InspectorDocumentSummary?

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
                let request = InspectorSummaryRequest(document: document)
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        outlineSection(summary: matchingSummary(for: request))
                        sectionDivider
                        statisticsSection(summary: matchingSummary(for: request), wordCount: document.wordCount)
                        sectionDivider
                        appearanceSection
                    }
                    .padding(16)
                }
                .task(id: request) {
                    let body = document.body
                    let worker = Task.detached(priority: .userInitiated) {
                        try InspectorDocumentSummary(request: request, body: body)
                    }

                    do {
                        let result = try await withTaskCancellationHandler {
                            try await worker.value
                        } onCancel: {
                            worker.cancel()
                        }
                        guard !Task.isCancelled else { return }
                        summary = result
                    } catch is CancellationError {
                        // A newer document request or a disappearing Inspector
                        // cancels the detached parser instead of leaving it running.
                    } catch {
                        NSLog("[MarkwiseInspector] summary generation failed: %@", String(describing: error))
                    }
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

    private func matchingSummary(for request: InspectorSummaryRequest) -> InspectorDocumentSummary? {
        guard summary?.request == request else { return nil }
        return summary
    }

    private func outlineSection(summary: InspectorDocumentSummary?) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionTitle("文档大纲")
            if let summary {
                if summary.headingCount == 0 {
                    Text("暂无标题")
                        .font(WorkbenchTypography.ui(12))
                        .foregroundStyle(palette.mutedInk)
                } else {
                    LazyVStack(alignment: .leading, spacing: 0) {
                        ForEach(Array(summary.visibleHeadings.enumerated()), id: \.offset) { index, item in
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

                    if summary.remainingHeadingCount > 0 {
                        Text("还有 \(summary.remainingHeadingCount.formatted()) 个标题未显示")
                            .font(WorkbenchTypography.ui(11))
                            .foregroundStyle(palette.mutedInk)
                            .padding(.top, 4)
                    }
                }
            } else {
                Text("正在生成大纲…")
                    .font(WorkbenchTypography.ui(12))
                    .foregroundStyle(palette.mutedInk)
            }
        }
    }

    private func statisticsSection(
        summary: InspectorDocumentSummary?,
        wordCount: Int
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionTitle("文档统计")
            statisticRow("字数", value: wordCount.formatted())
            statisticRow("字符数", value: summary?.characterCount.formatted() ?? "计算中…")
            statisticRow("预计阅读", value: "\(max(1, (wordCount + 219) / 220)) 分钟")
            statisticRow(
                "标题 / 表格",
                value: summary.map {
                    "\($0.headingCount.formatted()) / \($0.tableCount.formatted())"
                } ?? "计算中…"
            )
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
}

private struct InspectorSummaryRequest: Hashable, Sendable {
    let documentID: DocumentID
    let contentRevision: Int
    let updatedAt: Date
    let byteCount: Int

    init(document: MarkwiseDocument) {
        documentID = document.id
        contentRevision = document.contentRevision
        updatedAt = document.updatedAt
        byteCount = document.byteCount
    }
}

private struct InspectorDocumentSummary: Sendable {
    nonisolated static let maximumVisibleHeadings = 200

    let request: InspectorSummaryRequest
    let visibleHeadings: [InspectorHeadingItem]
    let headingCount: Int
    let tableCount: Int
    let characterCount: Int

    nonisolated init(request: InspectorSummaryRequest, body: String) throws {
        self.request = request

        var headings: [InspectorHeadingItem] = []
        var totalHeadings = 0
        var totalTables = 0
        var lineCount = 0
        var wasCancelled = false

        body.enumerateLines { line, stop in
            lineCount += 1
            if lineCount.isMultiple(of: 128), Task.isCancelled {
                wasCancelled = true
                stop = true
                return
            }

            let prefix = line.prefix { $0 == "#" }
            if (1...6).contains(prefix.count),
               line.dropFirst(prefix.count).first == " " {
                let title = line.dropFirst(prefix.count + 1)
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                if !title.isEmpty {
                    totalHeadings += 1
                    if headings.count < Self.maximumVisibleHeadings {
                        headings.append(InspectorHeadingItem(level: prefix.count, title: title))
                    }
                }
            }

            let trimmedLine = line.trimmingCharacters(in: .whitespaces)
            if trimmedLine.hasPrefix("|"), trimmedLine.contains("---") {
                totalTables += 1
            }
        }

        if wasCancelled || Task.isCancelled {
            throw CancellationError()
        }

        visibleHeadings = headings
        headingCount = totalHeadings
        tableCount = totalTables
        characterCount = body.count
    }

    var remainingHeadingCount: Int {
        max(0, headingCount - visibleHeadings.count)
    }
}

private struct InspectorHeadingItem: Sendable {
    let level: Int
    let title: String

    nonisolated init(level: Int, title: String) {
        self.level = level
        self.title = title
    }
}
#endif
