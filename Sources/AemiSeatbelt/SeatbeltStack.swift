internal import AemiLisp

enum SeatbeltStack {
    enum TreeFrame<Node, Wrap> {
        case visit(Node)
        case wrap(Wrap, Int)
    }

    static func popTrailing<T>(_ count: Int, from stack: inout [T]) -> [T] {
        guard count > 0 else { return [] }
        let start = stack.count - count
        let slice = Array(stack[start ..< stack.count])
        stack.removeSubrange(start ..< stack.count)
        return slice
    }

    static func reduceTree<Node, Wrap, Output>(
        roots: [Node],
        visit: (Node, inout [TreeFrame<Node, Wrap>], inout [Output]) -> Void,
        assemble: (Wrap, [Output]) -> Output?
    ) -> [Output] {
        var work: [TreeFrame<Node, Wrap>] = roots.reversed().map { .visit($0) }
        var out: [Output] = []
        while let frame = work.popLast() {
            switch frame {
                case .visit(let node):
                    visit(node, &work, &out)
                case .wrap(let wrapper, let count):
                    if let combined = assemble(wrapper, popTrailing(count, from: &out)) {
                        out.append(combined)
                    }
            }
        }
        return out
    }

    static func enqueueChildren<Node, Wrap>(
        _ children: [Node],
        wrap: Wrap,
        into work: inout [TreeFrame<Node, Wrap>]
    ) {
        work.append(.wrap(wrap, children.count))
        for child in children.reversed() { work.append(.visit(child)) }
    }
}

extension RangeReplaceableCollection where Element == SeatbeltDiagnostic {
    mutating func record(
        _ severity: SeatbeltDiagnostic.Severity,
        _ code: DiagnosticCode,
        _ message: String,
        at span: LispByteSpan,
        hint: String? = nil
    ) {
        append(SeatbeltDiagnostic(severity: severity, code: code, message: message, span: span, hint: hint))
    }
}
