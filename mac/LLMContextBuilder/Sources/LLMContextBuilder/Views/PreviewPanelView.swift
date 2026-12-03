import SwiftUI

struct PreviewPanelView: View {
    @Bindable var state: AppState

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            header
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color(nsColor: .textBackgroundColor)))
                .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(Color.primary.opacity(0.08)))
            footer
        }
        .padding(12)
    }

    private var header: some View {
        HStack {
            Text("Context Preview").font(.system(size: 15, weight: .semibold))
            Spacer()
            if state.hasDirectoryLoaded {
                Picker("", selection: $state.outputFormat) {
                    ForEach(OutputFormat.allCases) { format in
                        Text(format.label).tag(format)
                    }
                }
                .labelsHidden()
                .frame(width: 140)
            }
            if !state.previewContent.isEmpty {
                Button {
                    state.refresh()
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .rotationEffect(.degrees(state.loadingPreview ? 360 : 0))
                        .animation(state.loadingPreview ? .linear(duration: 0.8).repeatForever(autoreverses: false) : .default, value: state.loadingPreview)
                }
                .buttonStyle(RaisedButtonStyle())

                Button {
                    state.selections = []
                    state.previewContent = ""
                } label: {
                    Image(systemName: "trash")
                }
                .buttonStyle(RaisedButtonStyle())
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        if state.loadingPreview {
            VStack(spacing: 8) {
                ProgressView()
                Text("Loading preview...").font(.callout).foregroundStyle(.secondary)
                Text("Processing \(state.selectedFileCount) files").font(.caption).foregroundStyle(.tertiary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if state.selections.isEmpty {
            VStack(spacing: 8) {
                Image(systemName: "eye").font(.largeTitle).foregroundStyle(.secondary)
                Text("Select files to preview").foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            ScrollView {
                renderedPreview
                    .padding(10)
            }
        }
    }

    @ViewBuilder
    private var renderedPreview: some View {
        let sections = splitPreview(state.previewContent)
        VStack(alignment: .leading, spacing: 10) {
            if let structure = sections.structure {
                sectionBlock(title: "Project Structure", text: structure, tint: .blue)
            }
            if let contents = sections.contents, !contents.isEmpty {
                sectionBlock(title: "File Contents", text: contents, tint: .gray)
            }
            if sections.structure == nil && sections.contents == nil {
                if state.previewContent.isEmpty {
                    Text("No content to preview").foregroundStyle(.secondary)
                } else {
                    Text(state.previewContent).font(.system(.body, design: .monospaced)).textSelection(.enabled)
                }
            }
        }
    }

    private func sectionBlock(title: String, text: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                Circle().fill(tint).frame(width: 6, height: 6)
                Text(title).font(.caption).fontWeight(.semibold).foregroundStyle(.secondary)
            }
            Text(text)
                .font(.system(.caption, design: .monospaced))
                .textSelection(.enabled)
                .padding(8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(tint.opacity(0.07)))
        }
    }

    private struct PreviewSections {
        let structure: String?
        let contents: String?
    }

    private func splitPreview(_ content: String) -> PreviewSections {
        if let range = content.range(of: "<file_map>"), let endRange = content.range(of: "</file_map>") {
            let structure = String(content[range.upperBound..<endRange.lowerBound]).trimmingCharacters(in: .whitespacesAndNewlines)
            let remainder = content.replacingOccurrences(of: String(content[range.lowerBound..<endRange.upperBound]), with: "")
            return PreviewSections(structure: structure, contents: remainder.trimmingCharacters(in: .whitespacesAndNewlines))
        }
        if let range = content.range(of: "// File Map:") {
            let afterHeader = content[range.upperBound...]
            if let blankRange = afterHeader.range(of: "\n\n") {
                let structure = String(afterHeader[..<blankRange.lowerBound]).trimmingCharacters(in: .whitespacesAndNewlines)
                let remainder = String(afterHeader[blankRange.upperBound...])
                return PreviewSections(structure: structure, contents: remainder.trimmingCharacters(in: .whitespacesAndNewlines))
            }
        }
        return PreviewSections(structure: nil, contents: nil)
    }

    private var footer: some View {
        VStack(spacing: 8) {
            Button {
                state.copyToClipboard()
            } label: {
                Text(state.copySuccess ? "Copied!" : "Copy")
            }
            .buttonStyle(PrimaryPillButtonStyle(disabled: state.loading || state.selections.isEmpty))
            .disabled(state.loading || state.selections.isEmpty)

            statsBar
        }
    }

    private var statsBar: some View {
        let folders = state.selections.count - state.selectedFileCount
        return HStack(spacing: 6) {
            Text("\(state.selectedFileCount) files")
            if folders > 0 {
                Text("+ \(folders) folders")
            }
            Divider().frame(height: 10)
            Text("\(state.previewLineCount) lines")
            Divider().frame(height: 10)
            Text("~\(state.previewTokenEstimate) tokens")
        }
        .font(.caption)
        .foregroundStyle(.secondary)
        .padding(.horizontal, 10)
        .padding(.vertical, 4)
        .background(Capsule().fill(Color.primary.opacity(0.06)))
    }
}
