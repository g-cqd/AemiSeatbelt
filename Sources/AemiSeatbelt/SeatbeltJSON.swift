internal import AemiJSON
public import AemiLisp

/// Lossless non-recursive converter between SBPL text / `SBProfile` and `ProfileJSON` via `AemiJSON`.
public enum SeatbeltJSON {
    public struct ConversionResult: Sendable {
        public let profile: ProfileJSON
        public let diagnostics: [SeatbeltDiagnostic]
        public var hasErrors: Bool { diagnostics.contains { $0.severity == .error } }
    }

    public static func convertSBPL(_ source: String, path: String? = nil) -> ConversionResult {
        let parsed = SeatbeltParser.parse(source, path: path)
        let semantic = SeatbeltAnalyzer.analyze(parsed.profile)
        return ConversionResult(
            profile: toProfileJSON(parsed.profile),
            diagnostics: parsed.diagnostics + semantic
        )
    }

    public static func encodeBytes(_ profile: SBProfile) throws -> [UInt8] {
        try AemiJSON.JSONEncoder().encodeToBytes(toProfileJSON(profile))
    }

    public static func encodeString(_ profile: ProfileJSON) throws -> String {
        let bytes = try AemiJSON.JSONEncoder().encodeToBytes(profile)
        return String(decoding: bytes, as: UTF8.self)
    }

    public static func decodeProfileJSON(_ bytes: [UInt8]) throws -> ProfileJSON {
        try AemiJSON.JSONDecoder().decode(ProfileJSON.self, from: bytes)
    }

    public static func toSBPL(_ json: ProfileJSON, style: LispFormatter.Style = .pretty) -> String {
        toSBProfile(json).serialize(style: style)
    }

    public static func toProfileJSON(_ profile: SBProfile) -> ProfileJSON {
        let defs = profile.definitions.map { ProfileJSON.Definition(name: $0.name, value: $0.value) }
        let rules = profile.allRules.map { rule in
            let filters = rule.filters.map(filterToJSON)
            return ProfileJSON.Rule(
                action: rule.action.rawValue,
                operations: rule.operations.map(\.rawName),
                filters: filters.isEmpty ? nil : filters
            )
        }
        return ProfileJSON(
            version: profile.version,
            debugMode: profile.debugMode?.rawValue,
            imports: profile.imports.isEmpty ? nil : profile.imports,
            definitions: defs.isEmpty ? nil : defs,
            rules: rules.isEmpty ? nil : rules
        )
    }

    public static func toSBProfile(_ json: ProfileJSON) -> SBProfile {
        let zero = LispByteSpan(start: 0, end: 0)
        var stmts: [SBStatement] = []
        if let v = json.version { stmts.append(.version(v, span: zero)) }
        if let dbg = json.debugMode, let act = SandboxAction(rawValue: dbg) { stmts.append(.debug(act, span: zero)) }
        for imp in json.imports ?? [] { stmts.append(.importProfile(imp, span: zero)) }
        for def in json.definitions ?? [] { stmts.append(.define(name: def.name, value: def.value, span: zero)) }
        for rule in json.rules ?? [] {
            let act = SandboxAction(rawValue: rule.action) ?? .deny
            let ops = rule.operations.map { SBRule.Operation(name: $0, span: zero) }
            stmts.append(
                .rule(
                    SBRule(action: act, operations: ops, filters: (rule.filters ?? []).map(filterFromJSON), span: zero)
                )
            )
        }
        return SBProfile(statements: stmts)
    }

    private static func filterToJSON(_ root: SBFilter) -> ProfileJSON.Filter {
        enum Task {
            case lower(SBFilter)
            case wrap(String, Int)
        }
        var work: [Task] = [.lower(root)]
        var built: [ProfileJSON.Filter] = []
        while let task = work.popLast() {
            switch task {
                case .lower(let filter):
                    switch filter {
                        case .requireAll(let subs, _):
                            work.append(.wrap("require-all", subs.count))
                            for s in subs.reversed() { work.append(.lower(s)) }
                        case .requireAny(let subs, _):
                            work.append(.wrap("require-any", subs.count))
                            for s in subs.reversed() { work.append(.lower(s)) }
                        case .requireNot(let sub, _):
                            work.append(.wrap("require-not", 1))
                            work.append(.lower(sub))
                        case .path(let kind, let exprs, _), .mach(let kind, let exprs, _):
                            built.append(
                                ProfileJSON.Filter(type: kind.rawValue, values: exprs.map { $0.toLispValue() })
                            )
                        case .regex(let pats, _):
                            built.append(ProfileJSON.Filter(type: "regex", values: pats.map { .hashString($0) }))
                        case .network(let isRemote, let ep, _):
                            built.append(
                                ProfileJSON.Filter(type: isRemote ? "remote" : "local", values: ep.toLispArguments())
                            )
                        case .predicate(let name, let args, _):
                            built.append(ProfileJSON.Filter(type: name, values: args))
                        case .raw(let v, _):
                            built.append(ProfileJSON.Filter(type: "expression", values: [v]))
                    }
                case .wrap(let head, let count):
                    built.append(
                        ProfileJSON.Filter(type: head, filters: SeatbeltStack.popTrailing(count, from: &built))
                    )
            }
        }
        return built.last ?? ProfileJSON.Filter(type: "expression")
    }

    private static func filterFromJSON(_ root: ProfileJSON.Filter) -> SBFilter {
        let zero = LispByteSpan(start: 0, end: 0)
        enum Task {
            case lower(ProfileJSON.Filter)
            case wrap(String, Int)
        }
        var work: [Task] = [.lower(root)]
        var built: [SBFilter] = []
        while let task = work.popLast() {
            switch task {
                case .lower(let f):
                    if let subs = f.filters, ["require-all", "require-any", "require-not"].contains(f.type) {
                        work.append(.wrap(f.type, subs.count))
                        for s in subs.reversed() { work.append(.lower(s)) }
                    } else if f.type == "regex" {
                        let pats = (f.values ?? [])
                            .compactMap { val -> String? in
                                if case .hashString(let s) = val { return s }
                                if case .string(let s) = val { return s }
                                return nil
                            }
                        built.append(.regex(pats, span: zero))
                    } else {
                        built.append(.predicate(name: f.type, arguments: f.values ?? [], span: zero))
                    }
                case .wrap(let head, let count):
                    let subs = SeatbeltStack.popTrailing(count, from: &built)
                    if head == "require-all" {
                        built.append(.requireAll(subs, span: zero))
                    } else if head == "require-any" {
                        built.append(.requireAny(subs, span: zero))
                    } else if let first = subs.first {
                        built.append(.requireNot(first, span: zero))
                    }
            }
        }
        return built.last ?? .raw(.list([]), span: zero)
    }
}
