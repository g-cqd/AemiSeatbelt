public import AemiLisp

/// High-level, strongly-typed macOS Seatbelt configuration and compiler for Swift applications and CLIs.
///
/// Author rules declaratively via `@SeatbeltBuilder` (or mutably with `SeatbeltParameters` interning), validate them
/// statically with `SeatbeltAnalyzer`, and emit canonical `.sb` text plus `/usr/bin/sandbox-exec` argv.
public struct SeatbeltConfig: Sendable, Hashable {
    public enum Version: Int, Sendable, Hashable, Codable {
        case v1 = 1
        case v2 = 2
        case v3 = 3
    }

    public struct Compiled: Sendable, Hashable {
        public let profile: SBProfile
        public let source: String
        public let parameters: [(name: String, value: String)]
        public let diagnostics: [SeatbeltDiagnostic]

        /// Ready-to-pass `/usr/bin/sandbox-exec` flags: `["-D", "K=V", ..., "-p", source]`.
        public var sandboxExecArguments: [String] {
            parameters.flatMap { ["-D", "\($0.name)=\($0.value)"] } + ["-p", source]
        }

        public func formatted(style: LispFormatter.Style = .pretty) -> String {
            profile.serialize(style: style)
        }

        public static func == (lhs: Self, rhs: Self) -> Bool {
            lhs.source == rhs.source
                && lhs.parameters.map(\.name) == rhs.parameters.map(\.name)
                && lhs.parameters.map(\.value) == rhs.parameters.map(\.value)
        }

        public func hash(into hasher: inout Hasher) {
            hasher.combine(source)
            for (k, v) in parameters {
                hasher.combine(k)
                hasher.combine(v)
            }
        }
    }

    public var version: Version
    public var defaultAction: SandboxAction?
    public var statements: [SBStatement]
    public var parameters: SeatbeltParameters

    public init(
        _ version: Version = .v1,
        default defaultAction: SandboxAction? = .deny,
        parameters: SeatbeltParameters = SeatbeltParameters(),
        @SeatbeltBuilder _ content: () -> [SBStatement]
    ) {
        self.version = version
        self.defaultAction = defaultAction
        self.parameters = parameters
        self.statements = content()
    }

    public init(
        _ version: Version = .v1,
        default defaultAction: SandboxAction? = .deny,
        parameters: SeatbeltParameters = SeatbeltParameters(),
        statements: [SBStatement] = []
    ) {
        self.version = version
        self.defaultAction = defaultAction
        self.parameters = parameters
        self.statements = statements
    }

    public func withParameter(_ param: SBParam, _ value: String) -> Self {
        var copy = self
        copy.parameters.bind(param, to: value)
        return copy
    }

    public mutating func append(_ statement: SBStatement) {
        statements.append(statement)
    }

    public mutating func append(contentsOf more: [SBStatement]) {
        statements.append(contentsOf: more)
    }

    /// Assembles the full `SBProfile` (prepending `(version N)` and `(allow/deny default)` when configured).
    public func buildProfile() -> SBProfile {
        let zero = LispByteSpan(start: 0, end: 0)
        var all: [SBStatement] = [.version(version.rawValue, span: zero)]
        if let defaultAction {
            all.append(.rule(SBRule(action: defaultAction, operations: [SBRule.Operation(.default)])))
        }
        all.append(contentsOf: statements)
        return SBProfile(statements: all)
    }

    /// Compiles and optionally validates the configuration into a compact or pretty `Compiled` bundle.
    public func compile(
        style: LispFormatter.Style = .compact,
        validate: Bool = true,
        analyzerOptions: SeatbeltAnalyzer.Options = .standard
    ) throws(SeatbeltError) -> Compiled {
        let profile = buildProfile()
        let diags = validate ? SeatbeltAnalyzer.analyze(profile, options: analyzerOptions) : []
        let errors = diags.filter { $0.severity == .error }
        if !errors.isEmpty { throw SeatbeltError(errors) }
        return Compiled(
            profile: profile,
            source: profile.serialize(style: style),
            parameters: parameters.bindings,
            diagnostics: diags
        )
    }
}
