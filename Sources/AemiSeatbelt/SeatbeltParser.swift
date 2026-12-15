public import AemiLisp

/// Non-recursive Seatbelt (SBPL v1–v3) parser built on `AemiLisp.LispDocument`.
public enum SeatbeltParser {
    public struct ParseResult: Sendable {
        public let source: LispSource
        public let profile: SBProfile
        public let diagnostics: [SeatbeltDiagnostic]

        public var hasErrors: Bool {
            diagnostics.contains { $0.severity == .error }
        }
    }

    public static func parse(_ source: LispSource) -> ParseResult {
        let doc = LispParser.parse(source, dialect: .sbpl)
        var lowering = Lowering(document: doc)
        let statements = lowering.lowerRoots()
        let diags = doc.diagnostics.map(SeatbeltDiagnostic.from) + lowering.diagnostics
        return ParseResult(source: source, profile: SBProfile(statements: statements), diagnostics: diags)
    }

    public static func parse(_ text: String, path: String? = nil) -> ParseResult {
        parse(LispSource(text, path: path))
    }

    public static func parseStrict(_ text: String, path: String? = nil) throws(SeatbeltError) -> SBProfile {
        let result = parse(text, path: path)
        let analyzed = SeatbeltAnalyzer.analyze(result.profile)
        let errors = (result.diagnostics + analyzed).filter { $0.severity == .error }
        if !errors.isEmpty { throw SeatbeltError(errors) }
        return result.profile
    }
}
