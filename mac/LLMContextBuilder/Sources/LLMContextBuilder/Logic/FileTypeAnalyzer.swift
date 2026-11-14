import Foundation

struct FileTypeCount: Identifiable {
    let ext: String
    let count: Int
    var id: String { ext }
}

/// Port of `lib/file-types.ts`'s extension helpers.
enum FileTypeAnalyzer {
    static func fileExtension(of filename: String) -> String {
        let lower = filename.lowercased()
        if lower.hasPrefix(".") {
            let rest = lower.dropFirst()
            if !rest.contains(".") {
                return String(rest) // dotfiles like .gitignore, .env
            }
        }
        guard let dotIndex = lower.lastIndex(of: ".") else { return "" }
        return String(lower[lower.index(after: dotIndex)...])
    }

    static func shouldInclude(_ filename: String, selectedExtensions: Set<String>) -> Bool {
        selectedExtensions.isEmpty || selectedExtensions.contains(fileExtension(of: filename))
    }

    static func analyze(files: [String]) -> [FileTypeCount] {
        var counts: [String: Int] = [:]
        for file in files {
            counts[fileExtension(of: file), default: 0] += 1
        }
        return counts.map { FileTypeCount(ext: $0.key, count: $0.value) }
            .sorted { $0.ext < $1.ext }
    }
}
