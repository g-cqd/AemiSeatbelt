// @dl:disable structural-clone -- ergonomic variadic, array, and @SBFilterBuilder allow/deny DSL overloads
internal import AemiLisp

/// SwiftUI / `AemiCSS`-grade statement constructors for `@SeatbeltBuilder` blocks.
extension SBStatement {
    private static var zeroSpan: LispByteSpan { LispByteSpan(start: 0, end: 0) }

    public static func importProfile(_ name: String) -> Self {
        .importProfile(name, span: zeroSpan)
    }

    public static func debug(_ action: SandboxAction) -> Self {
        .debug(action, span: zeroSpan)
    }

    public static func rule(
        _ action: SandboxAction,
        operations: [SandboxOperation],
        filters: [SBFilter] = []
    ) -> Self {
        guard !operations.isEmpty else { return .schemeForm(.list([]), span: zeroSpan) }
        return .rule(SBRule(action: action, operations: operations.map { SBRule.Operation($0) }, filters: filters))
    }

    public static func rawRule(
        _ action: SandboxAction,
        operations: [String],
        filters: [SBFilter] = []
    ) -> Self {
        .rule(SBRule(action: action, operations: operations.map { SBRule.Operation(name: $0) }, filters: filters))
    }

    public static func allow(_ operations: SandboxOperation...) -> Self {
        rule(.allow, operations: operations)
    }

    public static func allow(_ operations: [SandboxOperation], filters: [SBFilter] = []) -> Self {
        rule(.allow, operations: operations, filters: filters)
    }

    public static func allow(
        _ operations: SandboxOperation...,
        @SBFilterBuilder where filters: () -> [SBFilter]
    ) -> Self {
        rule(.allow, operations: operations, filters: filters())
    }

    public static func allowRaw(_ operations: [String], filters: [SBFilter] = []) -> Self {
        rawRule(.allow, operations: operations, filters: filters)
    }

    public static func deny(_ operations: SandboxOperation...) -> Self {
        rule(.deny, operations: operations)
    }

    public static func deny(_ operations: [SandboxOperation], filters: [SBFilter] = []) -> Self {
        rule(.deny, operations: operations, filters: filters)
    }

    public static func deny(
        _ operations: SandboxOperation...,
        @SBFilterBuilder where filters: () -> [SBFilter]
    ) -> Self {
        rule(.deny, operations: operations, filters: filters())
    }

    public static func denyRaw(_ operations: [String], filters: [SBFilter] = []) -> Self {
        rawRule(.deny, operations: operations, filters: filters)
    }

    public static func withFilter(
        _ filter: SBFilter,
        @SeatbeltBuilder _ body: () -> [SBStatement]
    ) -> Self {
        .withFilter(filter, body(), span: zeroSpan)
    }
}
// @dl:enable structural-clone
