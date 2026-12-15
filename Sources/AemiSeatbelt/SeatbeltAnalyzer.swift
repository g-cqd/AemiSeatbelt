/// Non-recursive static semantic and security analyzer for `SBProfile`s.
///
/// Checks:
/// - `S010`: linear-time `AemiRegex.Pattern` validation on `(regex #"...")` filters
/// - `S006`: duplicate `(define ...)` bindings
/// - `S008`: duplicate / cyclic direct imports
/// - `W003`: shadowed or redundant rules (using `SeatbeltProofs.subpathBoundaryMatches`)
/// - `W005`: unfiltered high-risk operations (`process-exec`, `file-write*`, `system-kext-load`)
/// - `W007`: unknown operation names
/// - `W008`: unresolved Darwin `/tmp`, `/var`, or `/etc` symlink prefixes in path filters
public enum SeatbeltAnalyzer {
    public struct Options: Sendable, Hashable {
        public var warnUnknownOperations: Bool
        public var warnUnsafeUnfilteredAllow: Bool
        public var warnDarwinSymlinkPrefixes: Bool
        public var warnRedundantOrShadowedRules: Bool

        public init(
            warnUnknownOperations: Bool = true,
            warnUnsafeUnfilteredAllow: Bool = true,
            warnDarwinSymlinkPrefixes: Bool = true,
            warnRedundantOrShadowedRules: Bool = true
        ) {
            self.warnUnknownOperations = warnUnknownOperations
            self.warnUnsafeUnfilteredAllow = warnUnsafeUnfilteredAllow
            self.warnDarwinSymlinkPrefixes = warnDarwinSymlinkPrefixes
            self.warnRedundantOrShadowedRules = warnRedundantOrShadowedRules
        }

        public static let standard = Self()
    }

    public static func analyze(_ profile: SBProfile, options: Options = .standard) -> [SeatbeltDiagnostic] {
        var runner = Runner(options: options)
        runner.run(on: profile)
        return runner.diagnostics
    }

    public static func subpathCovers(root: String, target: String) -> Bool {
        let rBytes = Array(root.utf8)
        let tBytes = Array(target.utf8)
        guard !rBytes.isEmpty else { return false }
        let hasPrefix = tBytes.starts(with: rBytes) ? 1 : 0
        let rootIsSlash = (rBytes.count == 1 && rBytes[0] == 0x2F) ? 1 : 0
        let nextIsSlash = (tBytes.count > rBytes.count && tBytes[rBytes.count] == 0x2F) ? 1 : 0
        return SeatbeltProofs.subpathBoundaryMatches(
            rootLen: rBytes.count,
            targetLen: tBytes.count,
            hasPrefix: hasPrefix,
            rootIsSlash: rootIsSlash,
            nextCharIsSlash: nextIsSlash
        ) == 1
    }
}
