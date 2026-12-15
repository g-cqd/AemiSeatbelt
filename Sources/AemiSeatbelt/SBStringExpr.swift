public import AemiLisp

/// A path or string value inside a Seatbelt filter: a literal string, a `(param "KEY")` reference,
/// a `(string-append ...)` concatenation, or an arbitrary TinyScheme `LispValue`.
public enum SBStringExpr: Sendable, Hashable, Codable, ExpressibleByStringLiteral {
    case literal(String)
    case param(SBParam)
    case concat([SBStringExpr])
    case raw(LispValue)

    public init(stringLiteral value: StringLiteralType) {
        self = .literal(value)
    }

    /// Joins `component` onto this path/string expression (emitting `(string-append (param "K") "/sub")` for parameter bases).
    public func joining(_ component: String) -> Self {
        let suffix = component.hasPrefix("/") ? component : "/" + component
        switch self {
            case .literal(let base):
                return .literal(base.hasSuffix("/") ? base + String(suffix.dropFirst()) : base + suffix)
            case .param:
                return .concat([self, .literal(suffix)])
            case .concat(let parts):
                return .concat(parts + [.literal(suffix)])
            case .raw:
                return .concat([self, .literal(suffix)])
        }
    }

    /// Resolves macOS top-level symlinks (`/tmp`, `/var`, `/etc`) to `/private/...` so XNU vnode matching never misses!
    public static func canonicalDarwinPath(_ path: String) -> String {
        for prefix in ["/tmp", "/var", "/etc"] {
            if path == prefix { return "/private" + prefix }
            if path.hasPrefix(prefix + "/") { return "/private" + path }
        }
        return path
    }

    public func toLispValue() -> LispValue {
        switch self {
            case .literal(let s):
                return .string(s)
            case .param(let p):
                return .list([.symbol("param"), .string(p.name)])
            case .concat(let items):
                return .list([.symbol("string-append")] + items.map { $0.toLispValue() })
            case .raw(let v):
                return v
        }
    }
}

extension SBParam {
    /// Produces `(string-append (param "KEY") "/subpath")` safely without raw string interpolation.
    public func joining(_ component: String) -> SBStringExpr {
        SBStringExpr.param(self).joining(component)
    }
}
