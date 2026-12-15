internal import AemiInterner
internal import AemiLisp
internal import AemiRegex

extension SeatbeltAnalyzer {
    struct Runner {
        let options: Options
        var diagnostics: [SeatbeltDiagnostic] = []
        private var seenUnfiltered: [(op: SandboxOperation, action: SandboxAction)] = []
        private var seenSubpaths: [(op: SandboxOperation, action: SandboxAction, path: String)] = []

        init(options: Options) {
            self.options = options
        }

        mutating func run(on profile: SBProfile) {
            checkImportsAndDefinitions(profile)
            for rule in profile.allRules {
                analyzeRule(rule)
            }
        }

        private mutating func checkImportsAndDefinitions(_ profile: SBProfile) {
            var seenImports: Set<String> = []
            let interner = Interner(hashing: .keyedForProcess)
            var seenDefs: Set<Symbol> = []
            for stmt in profile.statements {
                switch stmt {
                    case .importProfile(let path, let span):
                        if !seenImports.insert(path).inserted {
                            diagnostics.record(.warning, .circularImport, "Duplicate import of '\(path)'.", at: span)
                        }
                    case .define(let name, _, let span):
                        if !seenDefs.insert(interner.intern(name)).inserted {
                            diagnostics.record(
                                .error,
                                .duplicateDefinition,
                                "Duplicate definition of '\(name)'.",
                                at: span
                            )
                        }
                    default:
                        break
                }
            }
        }

        private mutating func analyzeRule(_ rule: SBRule) {
            for op in rule.operations {
                guard let known = op.known else {
                    if options.warnUnknownOperations, !op.rawName.hasSuffix("*") {
                        diagnostics.record(
                            .warning,
                            .unknownOperation,
                            "Unknown Seatbelt operation '\(op.rawName)'.",
                            at: op.span
                        )
                    }
                    continue
                }
                if rule.filters.isEmpty {
                    checkUnfilteredRule(known, action: rule.action, span: rule.span)
                }
            }
            analyzeFilters(of: rule)
        }

        private mutating func checkUnfilteredRule(_ known: SandboxOperation, action: SandboxAction, span: LispByteSpan)
        {
            if options.warnUnsafeUnfilteredAllow, action == .allow, known != .default, known.isHighRiskWhenUnfiltered {
                diagnostics.record(
                    .warning,
                    .unsafeOperation,
                    "Unfiltered '(allow \(known.rawValue))' grants broad capability.",
                    at: span
                )
            }
            if options.warnRedundantOrShadowedRules,
                let earlier = seenUnfiltered.first(where: { $0.op.covers(known) && $0.action == action })
            {
                diagnostics.record(
                    .warning,
                    .redundantRule,
                    "Rule on '\(known.rawValue)' is redundant with earlier '(\(earlier.action.rawValue) \(earlier.op.rawValue))'.",
                    at: span
                )
            }
            seenUnfiltered.append((known, action))
        }

        private mutating func analyzeFilters(of rule: SBRule) {
            var work = Array(rule.filters.reversed())
            while let filter = work.popLast() {
                switch filter {
                    case .regex(let patterns, let span):
                        for pat in patterns where (try? Pattern(pat)) == nil {
                            diagnostics.record(
                                .error,
                                .invalidRegex,
                                "Invalid regular expression '\(pat)' in (regex ...) filter.",
                                at: span
                            )
                        }
                    case .path(let kind, let exprs, let span):
                        inspectPathFilter(kind: kind, exprs: exprs, span: span, rule: rule)
                    case .requireAll(let subs, _), .requireAny(let subs, _):
                        for sub in subs.reversed() { work.append(sub) }
                    case .requireNot(let sub, _):
                        work.append(sub)
                    case .mach, .network, .predicate, .raw:
                        break
                }
            }
        }

        private mutating func inspectPathFilter(
            kind: FilterType,
            exprs: [SBStringExpr],
            span: LispByteSpan,
            rule: SBRule
        ) {
            for case .literal(let path) in exprs {
                if options.warnDarwinSymlinkPrefixes, Self.hasUnresolvedDarwinSymlink(path) {
                    diagnostics.record(
                        .warning,
                        .unresolvedDarwinSymlinkPrefix,
                        "Path '\(path)' starts with a macOS symlink; XNU matches resolved vnodes under '/private\(path)'.",
                        at: span,
                        hint: "Use SBStringExpr.canonicalDarwinPath or '/private\(path)'."
                    )
                }
                guard kind == .subpath, options.warnRedundantOrShadowedRules else { continue }
                for op in rule.operations {
                    guard let known = op.known else { continue }
                    if seenSubpaths.contains(where: {
                        $0.action == rule.action && $0.op.covers(known) && subpathCovers(root: $0.path, target: path)
                    }) {
                        diagnostics.record(
                            .warning,
                            .redundantRule,
                            "Subpath '\(path)' is covered by an earlier subpath rule.",
                            at: span
                        )
                    }
                    seenSubpaths.append((known, rule.action, path))
                }
            }
        }

        private static func hasUnresolvedDarwinSymlink(_ path: String) -> Bool {
            ["/tmp", "/var", "/etc"].contains { path == $0 || path.hasPrefix($0 + "/") }
        }
    }
}
