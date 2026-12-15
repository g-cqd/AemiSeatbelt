public import AemiLisp

/// Top-level or nested statement inside a macOS Seatbelt profile (supporting SBPL v1–v3 TinyScheme control forms).
public indirect enum SBStatement: Sendable, Hashable, Codable {
    case version(Int, span: LispByteSpan)
    case debug(SandboxAction, span: LispByteSpan)
    case importProfile(String, span: LispByteSpan)
    case define(name: String, value: LispValue, span: LispByteSpan)
    case rule(SBRule)
    case withFilter(SBFilter, [SBStatement], span: LispByteSpan)
    case conditional(head: String, condition: LispValue, body: [SBStatement], span: LispByteSpan)
    case schemeForm(LispValue, span: LispByteSpan)

    /// Non-recursively lowers `statement` into `LispValue`.
    public func toLispValue() -> LispValue {
        SeatbeltStack.reduceTree(
            roots: [self],
            visit: { stmt, work, out in
                switch stmt {
                    case .version(let v, _):
                        out.append(.list([.symbol("version"), .integer(Int64(v))]))
                    case .debug(let act, _):
                        out.append(.list([.symbol("debug"), .symbol(act.rawValue)]))
                    case .importProfile(let path, _):
                        out.append(.list([.symbol("import"), .string(path)]))
                    case .define(let name, let val, _):
                        out.append(.list([.symbol("define"), .symbol(name), val]))
                    case .rule(let rule):
                        out.append(rule.toLispValue())
                    case .schemeForm(let raw, _):
                        out.append(raw)
                    case .withFilter(let filter, let body, _):
                        SeatbeltStack.enqueueChildren(
                            body,
                            wrap: [.symbol("with-filter"), filter.toLispValue()],
                            into: &work
                        )
                    case .conditional(let head, let cond, let body, _):
                        SeatbeltStack.enqueueChildren(body, wrap: [.symbol(head), cond], into: &work)
                }
            },
            assemble: { prefix, bodyVals in .list(prefix + bodyVals) }
        )
        .last ?? .list([])
    }
}
