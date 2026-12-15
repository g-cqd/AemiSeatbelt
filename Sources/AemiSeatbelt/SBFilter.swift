public import AemiLisp

/// Typed Seatbelt filter expression supporting path, Mach, network, regex, sysctl, IOKit, and boolean combinators.
public indirect enum SBFilter: Sendable, Hashable, Codable {
    case path(FilterType, [SBStringExpr], span: LispByteSpan)
    case regex([String], span: LispByteSpan)
    case mach(FilterType, [SBStringExpr], span: LispByteSpan)
    case network(isRemote: Bool, SBNetworkEndpoint, span: LispByteSpan)
    case predicate(name: String, arguments: [LispValue], span: LispByteSpan)
    case requireAll([SBFilter], span: LispByteSpan)
    case requireAny([SBFilter], span: LispByteSpan)
    case requireNot(SBFilter, span: LispByteSpan)
    case raw(LispValue, span: LispByteSpan)

    public var span: LispByteSpan {
        switch self {
            case .path(_, _, let s), .regex(_, let s), .mach(_, _, let s), .network(_, _, let s),
                .predicate(_, _, let s), .requireAll(_, let s), .requireAny(_, let s), .requireNot(_, let s),
                .raw(_, let s):
                s
        }
    }

    /// Non-recursively lowers this `SBFilter` into an `AemiLisp.LispValue`.
    public func toLispValue() -> LispValue {
        SeatbeltStack.reduceTree(
            roots: [self],
            visit: { filter, work, out in
                switch filter {
                    case .path(let kind, let exprs, _), .mach(let kind, let exprs, _):
                        out.append(.list([.symbol(kind.rawValue)] + exprs.map { $0.toLispValue() }))
                    case .regex(let patterns, _):
                        out.append(.list([.symbol("regex")] + patterns.map { .hashString($0) }))
                    case .network(let isRemote, let endpoint, _):
                        out.append(.list([.symbol(isRemote ? "remote" : "local")] + endpoint.toLispArguments()))
                    case .predicate(let name, let args, _):
                        out.append(.list([.symbol(name)] + args))
                    case .raw(let v, _):
                        out.append(v)
                    case .requireNot(let sub, _):
                        SeatbeltStack.enqueueChildren([sub], wrap: "require-not", into: &work)
                    case .requireAll(let subs, _):
                        SeatbeltStack.enqueueChildren(subs, wrap: "require-all", into: &work)
                    case .requireAny(let subs, _):
                        SeatbeltStack.enqueueChildren(subs, wrap: "require-any", into: &work)
                }
            },
            assemble: { head, args in .list([.symbol(head)] + args) }
        )
        .last ?? .list([])
    }
}
