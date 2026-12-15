internal import AemiLisp

extension SeatbeltParser {
    struct Lowering {
        enum BlockWrapper {
            case withFilter(SBFilter, LispByteSpan)
            case conditional(String, LispValue, LispByteSpan)

            func wrap(_ body: [SBStatement]) -> SBStatement {
                switch self {
                    case .withFilter(let filter, let span):
                        .withFilter(filter, body, span: span)
                    case .conditional(let head, let cond, let span):
                        .conditional(head: head, condition: cond, body: body, span: span)
                }
            }
        }

        let document: LispDocument
        var diagnostics: [SeatbeltDiagnostic] = []
        var sawVersion = false

        init(document: LispDocument) {
            self.document = document
        }

        mutating func lowerRoots() -> [SBStatement] {
            SeatbeltStack.reduceTree(
                roots: document.roots,
                visit: { id, work, built in
                    self.lowerOne(id, work: &work, built: &built)
                },
                assemble: { (wrapper: BlockWrapper, body) in wrapper.wrap(body) }
            )
        }

        private mutating func lowerOne(
            _ id: LispNodeID,
            work: inout [SeatbeltStack.TreeFrame<LispNodeID, BlockWrapper>],
            built: inout [SBStatement]
        ) {
            let node = document[id]
            guard node.kind == .list else {
                diagnostics.record(
                    .error,
                    .unexpectedToken,
                    "Expected '(' to start a Seatbelt declaration.",
                    at: node.span
                )
                return
            }
            let kids = document.children(of: id)
            guard let headID = kids.first, document[headID].kind == .symbol else {
                diagnostics.record(
                    .error,
                    .emptyListNotAllowed,
                    "Seatbelt form must start with a keyword or symbol.",
                    at: node.span
                )
                return
            }
            let head = document.rawText(of: headID)
            switch head {
                case "version":
                    if let stmt = parseVersion(kids: kids, span: node.span) { built.append(stmt) }
                case "debug", "import":
                    if let stmt = parseSingleHeader(head: head, kids: kids, span: node.span) { built.append(stmt) }
                case "define":
                    if let stmt = parseDefine(kids: kids, span: node.span) { built.append(stmt) }
                case "allow", "deny":
                    let act: SandboxAction = head == "allow" ? .allow : .deny
                    if let rule = parseRule(action: act, kids: kids, span: node.span) { built.append(.rule(rule)) }
                case "with-filter":
                    enqueueWithFilter(kids: kids, span: node.span, work: &work)
                case "when", "unless", "if":
                    enqueueConditional(head: head, kids: kids, span: node.span, work: &work, built: &built)
                default:
                    built.append(.schemeForm(LispValue.materialize(id, in: document), span: node.span))
            }
        }

        private mutating func parseVersion(kids: [LispNodeID], span: LispByteSpan) -> SBStatement? {
            guard kids.count == 2, let ver = document.integerValue(of: kids[1]) else {
                diagnostics.record(.error, .invalidVersion, "'version' expects one integer (1, 2, or 3).", at: span)
                return nil
            }
            if sawVersion {
                diagnostics.record(.error, .duplicateDefinition, "Duplicate (version ...) declaration.", at: span)
            }
            sawVersion = true
            if ver < 1 || ver > 3 {
                diagnostics.record(.error, .invalidVersion, "Unsupported Seatbelt version \(ver).", at: span)
            }
            return .version(Int(ver), span: span)
        }

        private mutating func parseSingleHeader(head: String, kids: [LispNodeID], span: LispByteSpan) -> SBStatement? {
            guard kids.count == 2 else {
                diagnostics.record(.error, .missingArgument, "'\(head)' expects exactly one argument.", at: span)
                return nil
            }
            let arg = kids[1]
            if head == "debug" {
                guard document[arg].kind == .symbol, let act = SandboxAction(rawValue: document.rawText(of: arg)) else {
                    diagnostics.record(.error, .invalidForm, "'debug' expects 'allow' or 'deny'.", at: span)
                    return nil
                }
                return .debug(act, span: span)
            }
            guard let path = document.stringValue(of: arg), !path.isEmpty else {
                diagnostics.record(.error, .missingArgument, "'import' expects a non-empty string path.", at: span)
                return nil
            }
            return .importProfile(path, span: span)
        }

        private mutating func parseDefine(kids: [LispNodeID], span: LispByteSpan) -> SBStatement? {
            guard kids.count >= 3 else {
                diagnostics.record(.error, .missingArgument, "'define' requires a name and body.", at: span)
                return nil
            }
            let target = kids[1]
            if document[target].kind == .symbol {
                return .define(
                    name: document.rawText(of: target),
                    value: LispValue.materialize(kids[2], in: document),
                    span: span
                )
            }
            if document[target].kind == .list, let fnSym = document.children(of: target).first,
                document[fnSym].kind == .symbol
            {
                let bodyVals = kids.dropFirst(2).map { LispValue.materialize($0, in: document) }
                return .define(
                    name: document.rawText(of: fnSym),
                    value: .list([.symbol("lambda"), LispValue.materialize(target, in: document)] + bodyVals),
                    span: span
                )
            }
            diagnostics.record(.error, .invalidForm, "Malformed 'define' target.", at: document[target].span)
            return nil
        }

        private mutating func enqueueWithFilter(
            kids: [LispNodeID],
            span: LispByteSpan,
            work: inout [SeatbeltStack.TreeFrame<LispNodeID, BlockWrapper>]
        ) {
            guard kids.count >= 3 else {
                diagnostics.record(
                    .error,
                    .missingArgument,
                    "'with-filter' requires a filter and at least one rule.",
                    at: span
                )
                return
            }
            SeatbeltStack.enqueueChildren(
                Array(kids.dropFirst(2)),
                wrap: .withFilter(parseFilter(kids[1]), span),
                into: &work
            )
        }

        private mutating func enqueueConditional(
            head: String,
            kids: [LispNodeID],
            span: LispByteSpan,
            work: inout [SeatbeltStack.TreeFrame<LispNodeID, BlockWrapper>],
            built: inout [SBStatement]
        ) {
            guard kids.count >= 3 else {
                diagnostics.record(.error, .missingArgument, "'\(head)' requires a condition and body.", at: span)
                return
            }
            let bodyIDs = Array(kids.dropFirst(2))
            guard bodyIDs.allSatisfy({ document[$0].kind == .list }) else {
                built.append(.schemeForm(.list(kids.map { LispValue.materialize($0, in: document) }), span: span))
                return
            }
            let cond = LispValue.materialize(kids[1], in: document)
            SeatbeltStack.enqueueChildren(bodyIDs, wrap: .conditional(head, cond, span), into: &work)
        }
    }
}
