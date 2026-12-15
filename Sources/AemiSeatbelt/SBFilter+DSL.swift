internal import AemiLisp

/// SwiftUI / `AemiCSS`-grade leading-dot filter constructors for `SBFilter`.
extension SBFilter {
    private static let zeroSpan = LispByteSpan(start: 0, end: 0)

    private static func pathFilter(_ kind: FilterType, _ exprs: [SBStringExpr]) -> Self {
        .path(kind, exprs, span: zeroSpan)
    }

    private static func stringPredicate(_ name: String, _ exprs: [SBStringExpr]) -> Self {
        .predicate(name: name, arguments: exprs.map { $0.toLispValue() }, span: zeroSpan)
    }

    // @dl:disable structural-clone -- ergonomic variadic and array leading-dot DSL overloads for subpath/literal/prefix
    public static func subpath(_ paths: SBStringExpr...) -> Self { pathFilter(.subpath, paths) }
    public static func subpath(_ paths: [SBStringExpr]) -> Self { pathFilter(.subpath, paths) }

    /// Canonicalizes macOS `/tmp`, `/var`, `/etc` symlinks to `/private/...` before creating a `subpath` filter.
    public static func canonicalSubpath(_ path: String) -> Self {
        pathFilter(.subpath, [.literal(SBStringExpr.canonicalDarwinPath(path))])
    }

    public static func literal(_ paths: SBStringExpr...) -> Self { pathFilter(.literal, paths) }
    public static func literal(_ paths: [SBStringExpr]) -> Self { pathFilter(.literal, paths) }

    public static func canonicalLiteral(_ path: String) -> Self {
        pathFilter(.literal, [.literal(SBStringExpr.canonicalDarwinPath(path))])
    }

    public static func prefix(_ paths: SBStringExpr...) -> Self { pathFilter(.prefix, paths) }
    public static func prefix(_ paths: [SBStringExpr]) -> Self { pathFilter(.prefix, paths) }
    // @dl:enable structural-clone

    public static func regex(_ patterns: String...) -> Self {
        .regex(patterns, span: zeroSpan)
    }

    public static func globalName(_ services: SBStringExpr...) -> Self {
        .mach(.globalName, services, span: zeroSpan)
    }

    public static func globalName(_ services: [SBStringExpr]) -> Self {
        .mach(.globalName, services, span: zeroSpan)
    }

    public static func localName(_ services: SBStringExpr...) -> Self {
        .mach(.localName, services, span: zeroSpan)
    }

    public static func xpcServiceName(_ services: SBStringExpr...) -> Self {
        .mach(.xpcServiceName, services, span: zeroSpan)
    }

    public static func remote(_ endpoint: SBNetworkEndpoint) -> Self {
        .network(isRemote: true, endpoint, span: zeroSpan)
    }

    public static func local(_ endpoint: SBNetworkEndpoint) -> Self {
        .network(isRemote: false, endpoint, span: zeroSpan)
    }

    public static func sysctlName(_ names: SBStringExpr...) -> Self { stringPredicate("sysctl-name", names) }
    public static func sysctlNamePrefix(_ prefixes: SBStringExpr...) -> Self {
        stringPredicate("sysctl-name-prefix", prefixes)
    }
    public static func iokitUserClientClass(_ classes: SBStringExpr...) -> Self {
        stringPredicate("iokit-user-client-class", classes)
    }
    public static func ipcPosixName(_ names: SBStringExpr...) -> Self { stringPredicate("ipc-posix-name", names) }
    public static func ipcPosixNamePrefix(_ prefixes: SBStringExpr...) -> Self {
        stringPredicate("ipc-posix-name-prefix", prefixes)
    }

    /// `(target self)`: confines `signal` or `process-info*` rules to the sandboxed process itself.
    public static var targetSelf: Self {
        .predicate(name: "target", arguments: [.symbol("self")], span: zeroSpan)
    }

    /// `(target same-sandbox)`: confines `signal` or `process-info*` rules to processes in the same sandbox.
    public static var targetSameSandbox: Self {
        .predicate(name: "target", arguments: [.symbol("same-sandbox")], span: zeroSpan)
    }

    public static func requireAll(@SBFilterBuilder _ content: () -> [SBFilter]) -> Self {
        .requireAll(content(), span: zeroSpan)
    }

    public static func requireAny(@SBFilterBuilder _ content: () -> [SBFilter]) -> Self {
        .requireAny(content(), span: zeroSpan)
    }

    public static func requireNot(_ filter: SBFilter) -> Self {
        .requireNot(filter, span: zeroSpan)
    }

    public static func requireNot(@SBFilterBuilder _ content: () -> [SBFilter]) -> Self {
        let items = content()
        return items.count == 1
            ? .requireNot(items[0], span: zeroSpan)
            : .requireNot(.requireAny(items, span: zeroSpan), span: zeroSpan)
    }
}
