public import AemiLisp

/// A single Seatbelt `(allow ...)` or `(deny ...)` rule over one or more operations and zero or more filters.
public struct SBRule: Sendable, Hashable, Codable {
    public struct Operation: Sendable, Hashable, Codable, ExpressibleByStringLiteral {
        public let rawName: String
        public let known: SandboxOperation?
        public let span: LispByteSpan

        public init(_ known: SandboxOperation, span: LispByteSpan = LispByteSpan(start: 0, end: 0)) {
            self.rawName = known.rawValue
            self.known = known
            self.span = span
        }

        public init(name: String, span: LispByteSpan = LispByteSpan(start: 0, end: 0)) {
            self.rawName = name
            self.known = SandboxOperation(rawValue: name)
            self.span = span
        }

        public init(stringLiteral value: StringLiteralType) {
            self.init(name: value)
        }
    }

    public let action: SandboxAction
    public let operations: [Operation]
    public let filters: [SBFilter]
    public let span: LispByteSpan

    public init(
        action: SandboxAction,
        operations: [Operation],
        filters: [SBFilter] = [],
        span: LispByteSpan = LispByteSpan(start: 0, end: 0)
    ) {
        self.action = action
        self.operations = operations
        self.filters = filters
        self.span = span
    }

    public func toLispValue() -> LispValue {
        let ops = operations.map { LispValue.symbol($0.rawName) }
        let filts = filters.map { $0.toLispValue() }
        return .list([.symbol(action.rawValue)] + ops + filts)
    }
}
