import Foundation

struct GitignoreRule {
    let regex: NSRegularExpression
    let negate: Bool
}

enum FileSystemError: LocalizedError {
    case unableToReadDirectory(String)

    var errorDescription: String? {
        switch self {
        case .unableToReadDirectory(let message):
            return "Unable to read directory: \(message)"
        }
    }
}

/// Loads a project's directory tree, honoring `.gitignore` (or a sensible
/// default ignore list when none exists). Ported from the app's original
/// Electron `get-directory-contents` handler, with three deliberate
/// correctness fixes over that version: `!negation` patterns are honored,
/// ignore matching uses the full relative path at every depth (not just the
/// bare name at the top level), and directory recursion guards against
/// symlink cycles.
enum FileSystemService {
    static let defaultIgnorePatterns = [
        "node_modules/**", "dist/**", "build/**", ".next/**", "coverage/**", ".git/**",
    ]

    /// `hiddenFolders` are folder names (e.g. ".git") skipped at any depth.
    /// Dot-folders not listed there are shown; dot-files are still skipped.
    static func loadTree(rootURL: URL, hiddenFolders: Set<String> = []) throws -> [FileNode] {
        let rules = readGitignorePatterns(rootURL: rootURL)
        let rootReal = rootURL.resolvingSymlinksInPath().path
        do {
            return try loadChildren(at: rootURL, relativePath: "", rules: rules, hiddenFolders: hiddenFolders, ancestorRealPaths: [rootReal])
        } catch {
            throw FileSystemError.unableToReadDirectory(error.localizedDescription)
        }
    }

    // MARK: - Directory traversal

    private static func loadChildren(
        at url: URL,
        relativePath: String,
        rules: [GitignoreRule],
        hiddenFolders: Set<String>,
        ancestorRealPaths: Set<String>
    ) throws -> [FileNode] {
        let fm = FileManager.default
        let entries = try fm.contentsOfDirectory(atPath: url.path)
        var nodes: [FileNode] = []

        for entry in entries {
            let entryURL = url.appendingPathComponent(entry)
            let entryRelativePath = relativePath.isEmpty ? entry : "\(relativePath)/\(entry)"
            if shouldIgnore(entryRelativePath, rules: rules) { continue }

            var isDir: ObjCBool = false
            guard fm.fileExists(atPath: entryURL.path, isDirectory: &isDir) else { continue }
            if entry.hasPrefix(".") && (!isDir.boolValue || hiddenFolders.contains(entry)) { continue }
            if isDir.boolValue && hiddenFolders.contains(entry) { continue }

            if isDir.boolValue {
                let realPath = entryURL.resolvingSymlinksInPath().path
                if ancestorRealPaths.contains(realPath) { continue }
                var nextAncestors = ancestorRealPaths
                nextAncestors.insert(realPath)
                let children =
                    (try? loadChildren(
                        at: entryURL, relativePath: entryRelativePath, rules: rules,
                        hiddenFolders: hiddenFolders, ancestorRealPaths: nextAncestors)) ?? []
                nodes.append(FileNode(name: entry, path: entryRelativePath, kind: .directory, children: children))
            } else {
                var size: Int64?
                if let attrs = try? fm.attributesOfItem(atPath: entryURL.path),
                    let sizeNum = attrs[.size] as? NSNumber
                {
                    size = sizeNum.int64Value
                }
                nodes.append(FileNode(name: entry, path: entryRelativePath, kind: .file, size: size))
            }
        }

        return nodes
    }

    // MARK: - Gitignore parsing

    static func readGitignorePatterns(rootURL: URL) -> [GitignoreRule] {
        let gitignoreURL = rootURL.appendingPathComponent(".gitignore")
        if let content = try? String(contentsOf: gitignoreURL, encoding: .utf8) {
            return parseGitignorePatterns(content)
        }
        return defaultIgnorePatterns.compactMap { pattern in
            globToRegex(pattern).map { GitignoreRule(regex: $0, negate: false) }
        }
    }

    static func parseGitignorePatterns(_ content: String) -> [GitignoreRule] {
        var rules: [GitignoreRule] = []
        for rawLine in content.components(separatedBy: "\n") {
            var line = rawLine.trimmingCharacters(in: .whitespaces)
            if line.isEmpty || line.hasPrefix("#") { continue }

            var negate = false
            if line.hasPrefix("!") {
                negate = true
                line = String(line.dropFirst())
            }

            let transformed = transformToGlob(line)
            if let regex = globToRegex(transformed) {
                rules.append(GitignoreRule(regex: regex, negate: negate))
            }
        }
        return rules
    }

    private static func looksLikeDirectory(_ pattern: String) -> Bool {
        !pattern.contains(".") && !pattern.contains("*")
    }

    private static func transformToGlob(_ line: String) -> String {
        if line.hasPrefix("/") {
            var pattern = String(line.dropFirst())
            if pattern.hasSuffix("/") {
                pattern.removeLast()
                pattern += "/**"
            } else if looksLikeDirectory(pattern) {
                pattern += "/**"
            }
            return pattern
        } else if line.hasSuffix("/") {
            // A trailing slash with no other "/" anchoring (e.g. "node_modules/")
            // means "this directory name, at any depth".
            let name = String(line.dropLast())
            return "**/\(name)/**"
        } else if !line.contains("/") {
            return looksLikeDirectory(line) ? "**/\(line)/**" : "**/\(line)"
        } else {
            return line
        }
    }

    /// Single-pass glob-to-regex conversion. (A naive sequential
    /// string-replace chain — escape dots, then `**`→`.*`, then `*`→`[^/]*`
    /// — re-corrupts the `.` and `*` characters it just introduced for `**`,
    /// so patterns like `*.log` silently fail to match. Scanning once avoids
    /// that.)
    ///
    /// A leading `**/` or trailing `/**` is treated as an *optional*
    /// prefix/suffix (`(?:.*/)?` / `(?:/.*)?`) rather than requiring a
    /// literal `/`, so a directory pattern like `**/node_modules/**` matches
    /// the directory itself (`node_modules`) as well as everything inside it
    /// — not just its contents.
    private static func globToRegex(_ pattern: String) -> NSRegularExpression? {
        var body = pattern
        var prefix = ""
        var suffix = ""
        if body.hasPrefix("**/") {
            prefix = "(?:.*/)?"
            body = String(body.dropFirst(3))
        }
        if body.hasSuffix("/**") {
            suffix = "(?:/.*)?"
            body = String(body.dropLast(3))
        }

        var result = ""
        let chars = Array(body)
        var i = 0
        while i < chars.count {
            let c = chars[i]
            switch c {
            case "*":
                if i + 1 < chars.count && chars[i + 1] == "*" {
                    result += ".*"
                    i += 1
                } else {
                    result += "[^/]*"
                }
            case "?":
                result += "."
            case ".":
                result += "\\."
            default:
                result += String(c)
            }
            i += 1
        }
        return try? NSRegularExpression(pattern: "^\(prefix)\(result)\(suffix)$")
    }

    /// Evaluates rules in order (as written in `.gitignore`); a later
    /// negation pattern can re-include a path an earlier pattern ignored.
    static func shouldIgnore(_ relativePath: String, rules: [GitignoreRule]) -> Bool {
        let normalized = relativePath.replacingOccurrences(of: "\\", with: "/")
        let range = NSRange(normalized.startIndex..., in: normalized)
        var ignored = false
        for rule in rules {
            if rule.regex.firstMatch(in: normalized, range: range) != nil {
                ignored = !rule.negate
            }
        }
        return ignored
    }
}
