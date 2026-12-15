/// Strongly-typed Seatbelt compile-time parameter key (`(param "NAME")` bound via `sandbox-exec -D NAME=VALUE`).
public struct SBParam: Sendable, Hashable, Codable, ExpressibleByStringLiteral, CustomStringConvertible {
    public let name: String

    public init(_ name: String) {
        self.name = name
    }

    public init(stringLiteral value: StringLiteralType) {
        self.name = value
    }

    public var description: String { name }
}
