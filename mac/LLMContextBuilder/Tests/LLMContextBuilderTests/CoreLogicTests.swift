import XCTest
@testable import LLMContextBuilder

final class CoreLogicTests: XCTestCase {
    private var tempDir: URL!

    override func setUpWithError() throws {
        tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)

        try write("console.log('hi')\n", "src/index.ts")
        try write("body { color: red; }\n", "src/style.css")
        try write("# Notes\n", "README.md")
        try write("node_modules/\n*.log\n!important.log\n", ".gitignore")
        try write("should be ignored\n", "node_modules/pkg/index.js")
        try write("noisy\n", "debug.log")
        try write("keep me\n", "important.log")
        try write("secret\n", ".env")
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: tempDir)
    }

    private func write(_ content: String, _ relativePath: String) throws {
        let url = tempDir.appendingPathComponent(relativePath)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try content.write(to: url, atomically: true, encoding: .utf8)
    }

    func testTreeLoadingHonorsGitignoreAndNegation() throws {
        let tree = try FileSystemService.loadTree(rootURL: tempDir)
        let paths = Set(TreeFilter.allPaths(tree))

        XCTAssertTrue(paths.contains("src"))
        XCTAssertTrue(paths.contains("src/index.ts"))
        XCTAssertTrue(paths.contains("README.md"))
        XCTAssertTrue(paths.contains("important.log"), "negation pattern should re-include important.log")

        XCTAssertFalse(paths.contains(".env"), "dotfiles should be hidden")
        XCTAssertFalse(paths.contains(".gitignore"), ".gitignore itself should not appear in the tree")
        XCTAssertFalse(paths.contains("debug.log"), "*.log should be ignored")
        XCTAssertFalse(paths.contains("node_modules"), "node_modules/ should be ignored")
    }

    func testContextGeneratorXMLFormat() {
        let output = ContextGenerator.generate(
            rootPath: tempDir.path, selections: ["src/index.ts", "README.md"], format: .xml)
        XCTAssertTrue(output.hasPrefix("<files>"))
        XCTAssertTrue(output.hasSuffix("</files>"))
        XCTAssertTrue(output.contains("<file_map>"))
        XCTAssertTrue(output.contains("<file path=\"src/index.ts\">"))
        XCTAssertTrue(output.contains("console.log"))
        XCTAssertTrue(output.contains("<file path=\"README.md\">"))
    }

    func testContextGeneratorCommentsFormat() {
        let output = ContextGenerator.generate(
            rootPath: tempDir.path, selections: ["src/index.ts"], format: .comments)
        XCTAssertTrue(output.hasPrefix("// File Map:"))
        XCTAssertTrue(output.contains("// src/index.ts"))
        XCTAssertTrue(output.contains("console.log"))
    }

    func testContextGeneratorNoneFormatDropsHeadersAndErrors() {
        let output = ContextGenerator.generate(
            rootPath: tempDir.path, selections: ["src/index.ts", "does/not/exist.ts"], format: .none)
        XCTAssertFalse(output.contains("File Map"))
        XCTAssertFalse(output.contains("src/index.ts"), "plain format has no path headers")
        XCTAssertTrue(output.contains("console.log"))
    }

    func testXMLEscapesSpecialCharacters() throws {
        try write("<tag attr=\"x\">&amp;</tag>\n", "weird.xml")
        let output = ContextGenerator.generate(rootPath: tempDir.path, selections: ["weird.xml"], format: .xml)
        XCTAssertFalse(output.contains("<tag attr=\"x\">"), "raw angle brackets must be escaped in xml output")
        XCTAssertTrue(output.contains("&lt;tag"))
    }

    func testSelectionCascadeSelectsDescendantsAndAncestors() throws {
        let tree = TreeSort.sortRecursively(try FileSystemService.loadTree(rootURL: tempDir))
        let rootPath = tempDir.path

        var selections: Set<String> = []
        selections = SelectionEngine.toggleSelect(path: "src", rootPath: rootPath, tree: tree, selections: selections)

        XCTAssertTrue(selections.contains("src"))
        XCTAssertTrue(selections.contains("src/index.ts"))
        XCTAssertTrue(selections.contains("src/style.css"))

        // Deselecting one child should clear the parent's "fully selected" state.
        selections = SelectionEngine.toggleSelect(path: "src/index.ts", rootPath: rootPath, tree: tree, selections: selections)
        XCTAssertFalse(selections.contains("src/index.ts"))
        XCTAssertFalse(selections.contains("src"), "parent must lose selection once a child is removed")
        XCTAssertTrue(selections.contains("src/style.css"), "sibling should remain selected")
    }

    func testFileTypeAnalyzer() {
        XCTAssertEqual(FileTypeAnalyzer.fileExtension(of: "index.ts"), "ts")
        XCTAssertEqual(FileTypeAnalyzer.fileExtension(of: ".gitignore"), "gitignore")
        XCTAssertEqual(FileTypeAnalyzer.fileExtension(of: "README"), "")
        XCTAssertTrue(FileTypeAnalyzer.shouldInclude("a.ts", selectedExtensions: []))
        XCTAssertFalse(FileTypeAnalyzer.shouldInclude("a.ts", selectedExtensions: ["css"]))
    }
}
