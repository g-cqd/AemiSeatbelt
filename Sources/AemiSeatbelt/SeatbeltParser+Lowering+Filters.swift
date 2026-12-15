internal import AemiLisp

extension SeatbeltParser.Lowering {
    private enum FilterGroup {
        case all(LispByteSpan)
        case any(LispByteSpan)
        case not(LispByteSpan)

        func wrap(_ subs: [SBFilter]) -> SBFilter? {
            switch self {
                case .all(let span): .requireAll(subs, span: span)
                case .any(let span): .requireAny(subs, span: span)
                case .not(let span): subs.first.map { .requireNot($0, span: span) }
            }
        }
    }

    mutating func parseRule(action: SandboxAction, kids: [LispNodeID], span: LispByteSpan) -> SBRule? {
        guard kids.count >= 2 else {
            diagnostics.record(
                .error,
                .missingArgument,
                "'\(action.rawValue)' requires at least one operation.",
                at: span
            )
            return nil
        }
        var ops: [SBRule.Operation] = []
        var idx = 1
        while idx < kids.count, document[kids[idx]].kind == .symbol {
            let opID = kids[idx]
            ops.append(SBRule.Operation(name: document.rawText(of: opID), span: document[opID].span))
            idx += 1
        }
        guard !ops.isEmpty else {
            diagnostics.record(
                .error,
                .invalidOperation,
                "Expected operation symbol after '\(action.rawValue)'.",
                at: span
            )
            return nil
        }
        return SBRule(action: action, operations: ops, filters: kids[idx...].map { parseFilter($0) }, span: span)
    }

    mutating func parseFilter(_ rootID: LispNodeID) -> SBFilter {
        SeatbeltStack.reduceTree(
            roots: [rootID],
            visit: { id, work, stack in
                self.parseFilterNode(id, work: &work, stack: &stack)
            },
            assemble: { (group: FilterGroup, subs) in group.wrap(subs) }
        )
        .last ?? .raw(.list([]), span: document[rootID].span)
    }

    private mutating func parseFilterNode(
        _ id: LispNodeID,
        work: inout [SeatbeltStack.TreeFrame<LispNodeID, FilterGroup>],
        stack: inout [SBFilter]
    ) {
        let node = document[id]
        guard node.kind == .list, let headID = document.children(of: id).first, document[headID].kind == .symbol else {
            stack.append(.raw(LispValue.materialize(id, in: document), span: node.span))
            return
        }
        let kids = document.children(of: id)
        let head = document.rawText(of: headID)
        let args = Array(kids.dropFirst())
        switch head {
            case "require-all":
                SeatbeltStack.enqueueChildren(args, wrap: .all(node.span), into: &work)
            case "require-any":
                SeatbeltStack.enqueueChildren(args, wrap: .any(node.span), into: &work)
            case "require-not":
                guard let first = args.first else {
                    diagnostics.record(.error, .missingArgument, "'require-not' expects one filter.", at: node.span)
                    stack.append(.raw(LispValue.materialize(id, in: document), span: node.span))
                    return
                }
                if args.count > 1 {
                    diagnostics.record(.error, .tooManyArguments, "'require-not' takes only one filter.", at: node.span)
                }
                SeatbeltStack.enqueueChildren([first], wrap: .not(node.span), into: &work)
            default:
                stack.append(parseLeafFilter(head: head, args: args, span: node.span))
        }
    }

    private mutating func parseLeafFilter(head: String, args: [LispNodeID], span: LispByteSpan) -> SBFilter {
        switch head {
            case "literal", "subpath", "prefix", "path", "home-subpath", "home-literal", "home-prefix":
                if args.isEmpty { diagnostics.record(.error, .missingArgument, "'\(head)' requires a path.", at: span) }
                return .path(FilterType(rawValue: head) ?? .literal, args.map(parseStringExpr), span: span)
            case "regex":
                if args.isEmpty {
                    diagnostics.record(.error, .missingArgument, "'regex' requires a pattern.", at: span)
                }
                let pats = args.compactMap { document.stringValue(of: $0) }
                return pats.count == args.count
                    ? .regex(pats, span: span)
                    : .predicate(
                        name: head,
                        arguments: args.map { LispValue.materialize($0, in: document) },
                        span: span
                    )
            case "global-name", "global-name-prefix", "local-name", "local-name-prefix", "xpc-service-name",
                "xpc-service-name-prefix":
                return .mach(FilterType(rawValue: head) ?? .globalName, args.map(parseStringExpr), span: span)
            default:
                return .predicate(
                    name: head,
                    arguments: args.map { LispValue.materialize($0, in: document) },
                    span: span
                )
        }
    }

    private func parseStringExpr(_ id: LispNodeID) -> SBStringExpr {
        if document[id].kind == .string, let str = document.stringValue(of: id) { return .literal(str) }
        guard document[id].kind == .list else { return .raw(LispValue.materialize(id, in: document)) }
        let kids = document.children(of: id)
        if kids.count == 2, document[kids[0]].kind == .symbol, document.rawText(of: kids[0]) == "param",
            let key = document.stringValue(of: kids[1])
        {
            return .param(SBParam(key))
        }
        if kids.count >= 2, document[kids[0]].kind == .symbol, document.rawText(of: kids[0]) == "string-append" {
            return .concat(kids.dropFirst().map(parseConcatPart))
        }
        return .raw(LispValue.materialize(id, in: document))
    }

    private func parseConcatPart(_ id: LispNodeID) -> SBStringExpr {
        if let s = document.stringValue(of: id) { return .literal(s) }
        if document[id].kind == .list {
            let sub = document.children(of: id)
            if sub.count == 2, document.rawText(of: sub[0]) == "param", let p = document.stringValue(of: sub[1]) {
                return .param(SBParam(p))
            }
        }
        return .raw(LispValue.materialize(id, in: document))
    }
}
