import Foundation
// Verbatim logic from Sources/TVCore/SingleSpider.swift (ImportedFiles), stubs for storedName/availableName.
enum ImportedFiles {
    static func subscriptions(among files: [URL]) -> [URL] {
        let subscriptions = files.filter { !isScript($0) }
        return subscriptions.isEmpty ? files : subscriptions
    }
    static func isScript(_ file: URL) -> Bool { ["js", "mjs", "py", "yxjs", "yxpy"].contains(file.pathExtension.lowercased()) }
    static func isScript(name: String) -> Bool { ["js", "mjs", "py", "yxjs", "yxpy"].contains((name as NSString).pathExtension.lowercased()) }
}
let file = { (name: String) in URL(fileURLWithPath: "/picked/" + name) }
let scripts = [file("a.py"), file("b.PY"), file("c.js"), file("d.mjs")]
precondition(ImportedFiles.subscriptions(among: scripts) == scripts)
precondition(ImportedFiles.subscriptions(among: [file("a.py"), file("sub.json"), file("c.js"), file("live.m3u")]) == [file("sub.json"), file("live.m3u")])
precondition(ImportedFiles.subscriptions(among: [file("one.json"), file("two.json")]) == [file("one.json"), file("two.json")])
precondition(ImportedFiles.subscriptions(among: [file("only.py")]) == [file("only.py")])
precondition(ImportedFiles.subscriptions(among: [file("list.txt")]) == [file("list.txt")])
precondition(ImportedFiles.subscriptions(among: []).isEmpty)
print("ALL PASS")
