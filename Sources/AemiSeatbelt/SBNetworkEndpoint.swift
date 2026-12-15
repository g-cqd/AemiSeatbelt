public import AemiLisp

/// Typed network or Unix-domain socket endpoint predicate for `local` / `remote` Seatbelt filters.
public enum SBNetworkEndpoint: Sendable, Hashable, Codable {
    public enum Transport: String, Sendable, Hashable, Codable {
        case ip
        case tcp
        case udp
    }

    public enum Host: Sendable, Hashable, Codable {
        case any
        case localhost

        public var sbplHost: String {
            switch self {
                case .any: "*"
                case .localhost: "localhost"
            }
        }
    }

    case endpoint(Transport, Host, port: UInt16?)
    case unixSocket(pathFilter: FilterType?, target: SBStringExpr?)

    public static func ip(_ host: Host = .any, port: UInt16? = nil) -> Self {
        .endpoint(.ip, host, port: port)
    }

    public static func tcp(_ host: Host = .any, port: UInt16? = nil) -> Self {
        .endpoint(.tcp, host, port: port)
    }

    public static func udp(_ host: Host = .any, port: UInt16? = nil) -> Self {
        .endpoint(.udp, host, port: port)
    }

    /// Matches any `AF_UNIX` socket `(remote unix-socket)`.
    public static let anyUnixSocket = Self.unixSocket(pathFilter: nil, target: nil)

    /// Matches an `AF_UNIX` socket at an exact literal path `(remote unix-socket (path-literal ...))`.
    public static func unixLiteral(_ path: SBStringExpr) -> Self {
        .unixSocket(pathFilter: .literal, target: path)
    }

    /// Matches any `AF_UNIX` socket under `subpath` `(remote unix-socket (subpath ...))`.
    public static func unixSubpath(_ path: SBStringExpr) -> Self {
        .unixSocket(pathFilter: .subpath, target: path)
    }

    public func toLispArguments() -> [LispValue] {
        switch self {
            case .endpoint(let proto, let host, let port):
                let portStr = port.map(String.init) ?? "*"
                return [.symbol(proto.rawValue), .string("\(host.sbplHost):\(portStr)")]
            case .unixSocket(let filter, let target):
                guard let filter, let target else { return [.symbol("unix-socket")] }
                let head = filter == .literal ? "path-literal" : filter.rawValue
                return [.symbol("unix-socket"), .list([.symbol(head), target.toLispValue()])]
        }
    }
}
