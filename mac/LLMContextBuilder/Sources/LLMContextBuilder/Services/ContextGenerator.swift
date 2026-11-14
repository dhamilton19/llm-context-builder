import Foundation

/// Turns a set of selected relative paths into the final text handed to the
/// preview panel / clipboard. Faithful port of the Electron `read-files`
/// handler's file-map builder and the three output-format templates, with
/// one deliberate fix: XML output escapes `path`/content instead of raw
/// string interpolation (the JS version could emit malformed XML).
enum ContextGenerator {
    static func generate(rootPath: String, selections: [String], format: OutputFormat) -> String {
        let fileMap = buildFileMap(rootPath: rootPath, selections: selections)
        var output = ""

        switch format {
        case .xml:
            output = "<files>\n"
            if !fileMap.isEmpty {
                output += "  <file_map>\n\(fileMap)\n  </file_map>\n\n"
            }
        case .comments:
            if !fileMap.isEmpty {
                let commented = fileMap.components(separatedBy: "\n").map { "// \($0)" }.joined(separator: "\n")
                output += "// File Map:\n\(commented)\n\n"
            }
        case .none:
            break
        }

        for relativePath in selections {
            let fullURL = URL(fileURLWithPath: rootPath).appendingPathComponent(relativePath)
            var isDir: ObjCBool = false
            let exists = FileManager.default.fileExists(atPath: fullURL.path, isDirectory: &isDir)

            if exists && !isDir.boolValue {
                if let content = try? String(contentsOf: fullURL, encoding: .utf8) {
                    switch format {
                    case .xml:
                        output += "  <file path=\"\(xmlEscape(relativePath))\">\n\(xmlEscape(content))\n  </file>\n"
                    case .comments:
                        output += "// \(relativePath)\n\(content)\n\n"
                    case .none:
                        output += content + "\n\n"
                    }
                } else {
                    switch format {
                    case .xml:
                        output += "  <file path=\"\(xmlEscape(relativePath))\" error=\"Unable to read\" />\n"
                    case .comments:
                        output += "// \(relativePath) (Error: Unable to read)\n\n"
                    case .none:
                        break
                    }
                }
            } else if exists && isDir.boolValue {
                if format == .xml {
                    output += "  <directory path=\"\(xmlEscape(relativePath))\" />\n"
                }
            } else {
                switch format {
                case .xml:
                    output += "  <file path=\"\(xmlEscape(relativePath))\" error=\"Unable to read\" />\n"
                case .comments:
                    output += "// \(relativePath) (Error: Unable to read)\n\n"
                case .none:
                    break
                }
            }
        }

        if format == .xml {
            output += "</files>"
        } else {
            output = output.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return output
    }

    private static func xmlEscape(_ string: String) -> String {
        string
            .replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "\"", with: "&quot;")
    }

    // MARK: - File map (ASCII tree of only the selected paths)

    private final class MapNode {
        let name: String
        var isDirectory: Bool
        var children: [MapNode] = []
        init(name: String, isDirectory: Bool) {
            self.name = name
            self.isDirectory = isDirectory
        }
    }

    static func buildFileMap(rootPath: String, selections: [String]) -> String {
        guard !selections.isEmpty else { return "" }

        let root = MapNode(name: "", isDirectory: true)
        for path in selections.sorted() {
            let parts = path.split(whereSeparator: { $0 == "/" || $0 == "\\" }).map(String.init)
            guard !parts.isEmpty else { continue }
            var current = root
            for (index, part) in parts.enumerated() {
                let isLast = index == parts.count - 1
                if let existing = current.children.first(where: { $0.name == part }) {
                    current = existing
                } else {
                    let node = MapNode(name: part, isDirectory: !isLast)
                    current.children.append(node)
                    current = node
                }
            }
        }

        sortMapNode(root)

        var lines = [rootPath]
        render(root, prefix: "", into: &lines)
        return lines.joined(separator: "\n")
    }

    private static func sortMapNode(_ node: MapNode) {
        node.children.sort { a, b in
            if a.isDirectory != b.isDirectory { return a.isDirectory }
            return a.name.localizedStandardCompare(b.name) == .orderedAscending
        }
        for child in node.children { sortMapNode(child) }
    }

    private static func render(_ node: MapNode, prefix: String, into lines: inout [String]) {
        for (index, child) in node.children.enumerated() {
            let isLastChild = index == node.children.count - 1
            let connector = isLastChild ? "└── " : "├── "
            lines.append(prefix + connector + child.name)
            if child.isDirectory && !child.children.isEmpty {
                let childPrefix = prefix + (isLastChild ? "    " : "│   ")
                render(child, prefix: childPrefix, into: &lines)
            }
        }
    }
}
