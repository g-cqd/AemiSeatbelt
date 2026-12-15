public import AemiLisp

/// Complete parsed or DSL-authored macOS Seatbelt profile, preserving ordered `statements` plus indexed convenience projections.
public struct SBProfile: Sendable, Hashable, Codable {
    public let version: Int?
    public let debugMode: SandboxAction?
    public let imports: [String]
    public let definitions: [(name: String, value: LispValue)]
    public let statements: [SBStatement]

    enum CodingKeys: String, CodingKey {
        case statements
    }

    public init(statements: [SBStatement]) {
        self.statements = statements
        var ver: Int?
        var dbg: SandboxAction?
        var imps: [String] = []
        var defs: [(String, LispValue)] = []
        for stmt in statements {
            switch stmt {
                case .version(let v, _): ver = ver ?? v
                case .debug(let d, _): dbg = d
                case .importProfile(let p, _): imps.append(p)
                case .define(let n, let val, _): defs.append((n, val))
                default: break
            }
        }
        self.version = ver
        self.debugMode = dbg
        self.imports = imps
        self.definitions = defs
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decoded = try container.decode([SBStatement].self, forKey: .statements)
        self.init(statements: decoded)
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(statements, forKey: .statements)
    }

    public static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.statements == rhs.statements
    }

    public func hash(into hasher: inout Hasher) {
        hasher.combine(statements)
    }

    /// All top-level and nested `SBRule` declarations in evaluation order (flattened non-recursively).
    public var allRules: [SBRule] {
        var out: [SBRule] = []
        var stack = Array(statements.reversed())
        while let stmt = stack.popLast() {
            switch stmt {
                case .rule(let r): out.append(r)
                case .withFilter(_, let body, _), .conditional(_, _, let body, _):
                    for child in body.reversed() { stack.append(child) }
                default: break
            }
        }
        return out
    }

    /// Serializes this profile into canonical SBPL source text (`.compact` for `sandbox-exec -p`, `.pretty` for human/file output).
    public func serialize(style: LispFormatter.Style = .pretty) -> String {
        LispFormatter.formatAll(statements.map { $0.toLispValue() }, style: style)
    }
}
