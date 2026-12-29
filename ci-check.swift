import Foundation
enum ImportedFiles {
public static func subscriptions(among files: [URL]) -> [URL] {
    let subscriptions = files.filter { !isScript($0) }
    return subscriptions.isEmpty ? files : subscriptions
}
static func isScript(_ file: URL) -> Bool { ["js", "mjs", "py", "yxjs", "yxpy"].contains(file.pathExtension.lowercased()) }
/// `isScript(_:)` for a picked file's name, before it has an address here.
static func isScript(name: String) -> Bool { ["js", "mjs", "py", "yxjs", "yxpy"].contains((name as NSString).pathExtension.lowercased()) }

public static func storedName(for fileName: String) -> String? {
    let name = fileName.replacingOccurrences(of: "/", with: "_").trimmingCharacters(in: CharacterSet(charactersIn: ". "))
    return name.isEmpty ? nil : name
}
public static func availableName(for name: String, taken: Set<String>) -> String? {
    guard let name = storedName(for: name) else { return nil }
    let lower = Set(taken.map { $0.lowercased() })
    guard lower.contains(name.lowercased()) else { return name }
    // A stored name never starts with a dot (`storedName(for:)` trims it: ".hidden" is stored as "hidden"), so
    // there is always a base before the extension.
    let ext = (name as NSString).pathExtension
    let base = (name as NSString).deletingPathExtension
    var number = 2
    while true {
        let candidate = ext.isEmpty ? "\(base) \(number)" : "\(base) \(number).\(ext)"
        if !lower.contains(candidate.lowercased()) { return candidate }
        number += 1
    }
}
public struct Plan: Equatable, Sendable {
    public struct Item: Equatable, Sendable {
        /// The stored name the file replaces when the viewer chooses Replace.
        public let name: String
        /// Whether another stored file (or an earlier file of this pick) already has that name.
        public let isConflict: Bool
        /// The name the file is stored under when the viewer chooses Keep Both; `name` itself when it does not clash.
        public let keptName: String
    }
    public let items: [Item]
    /// The files that Keep Both cannot rename: in a pick with a subscription, its scripts are files it
    /// refers to by name (a bare `api` like `视频1.js`, #2902), so a renamed copy would leave the subscription
    /// pointing at the earlier one. Nothing in the subscription is rewritten; Keep Both is refused instead,
    /// before anything is written (`canKeepBoth`).
    public let siblingConflicts: [String]
    public var hasConflicts: Bool { items.contains(where: \.isConflict) }
    /// Whether Keep Both can store every clashing file under a free name without breaking a reference.
    public var canKeepBoth: Bool { siblingConflicts.isEmpty }
    /// The clashing files' names, in the order they were picked.
    public var conflictingNames: [String] { items.filter(\.isConflict).map(\.name) }
    /// The free names the clashing files take when both copies are kept.
    public var keptNames: [String] { items.filter(\.isConflict).map(\.keptName) }
}
public static func plan(forNames names: [String], existing: Set<String>) -> Plan {
    var taken = Set(existing.map { $0.lowercased() })
    var items: [Plan.Item] = []
    // A pick with a subscription in it (`subscriptions(among:)`): its scripts are supporting files.
    let hasSubscription = names.contains { !isScript(name: $0) }
    for raw in names {
        guard let name = storedName(for: raw) else {
            items.append(Plan.Item(name: raw, isConflict: false, keptName: raw))
            continue
        }
        let clash = taken.contains(name.lowercased())
        let kept = clash ? (availableName(for: name, taken: taken) ?? name) : name
        taken.insert(kept.lowercased())
        items.append(Plan.Item(name: existing.first { $0.lowercased() == name.lowercased() } ?? name, isConflict: clash, keptName: kept))
    }
    // Only a supporting script blocks Keep Both: a subscription is imported under its kept name, so
    // renaming one breaks nothing (#10799).
    let siblings = items.indices.filter { index in
        hasSubscription && items[index].isConflict && isScript(name: items[index].name)
    }
    return Plan(items: items, siblingConflicts: siblings.map { items[$0].name })
}
}
let file = { (name: String) in URL(fileURLWithPath: "/picked/" + name) }
let scripts = [file("a.py"), file("b.PY"), file("c.js"), file("d.mjs")]
precondition(ImportedFiles.subscriptions(among: scripts) == scripts)
precondition(ImportedFiles.subscriptions(among: [file("a.py"), file("sub.json"), file("c.js"), file("live.m3u")]) == [file("sub.json"), file("live.m3u")])
precondition(ImportedFiles.subscriptions(among: [file("one.json"), file("two.json")]) == [file("one.json"), file("two.json")])
precondition(ImportedFiles.subscriptions(among: [file("only.py")]) == [file("only.py")])
precondition(ImportedFiles.subscriptions(among: []).isEmpty)
let plan = ImportedFiles.plan(forNames: ["tvbox.json", "other.json", "TVBox.json", "TVBox.json"], existing: ["tvbox.json", "tvbox 2.json"])
precondition(plan.siblingConflicts.isEmpty && plan.canKeepBoth)
precondition(plan.items.map(\.keptName) == ["tvbox 3.json", "other.json", "TVBox 4.json", "TVBox 5.json"])
let samePick = ImportedFiles.plan(forNames: ["dup.json", "dup.json"], existing: [])
precondition(samePick.siblingConflicts.isEmpty && samePick.canKeepBoth)
let script = ImportedFiles.plan(forNames: ["tvbox.json", "视频1.js"], existing: ["视频1.js"])
precondition(script.siblingConflicts == ["视频1.js"] && !script.canKeepBoth)
precondition(ImportedFiles.plan(forNames: ["a.js", "b.py"], existing: ["a.js", "b.py"]).canKeepBoth)
print("ALL PASS")
