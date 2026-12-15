public import AemiLisp
internal import AemiText

/// Structured Seatbelt diagnostic bridging `AemiLisp` source spans and `DiagnosticCode`s.
public struct SeatbeltDiagnostic: Sendable, Hashable, Codable, CustomStringConvertible {
    public enum Severity: String, Sendable, Hashable, Codable {
        case error
        case warning
        case note
    }

    public let severity: Severity
    public let code: DiagnosticCode
    public let message: String
    public let span: LispByteSpan
    public let hint: String?

    public init(
        severity: Severity,
        code: DiagnosticCode,
        message: String,
        span: LispByteSpan = LispByteSpan(start: 0, end: 0),
        hint: String? = nil
    ) {
        self.severity = severity
        self.code = code
        self.message = message
        self.span = span
        self.hint = hint
    }

    public func format(in source: LispSource) -> String {
        let loc = source.location(of: span).start
        let prefix = source.path.map { "\($0):" } ?? ""
        let hintPart = hint.map { " (hint: \($0))" } ?? ""
        return "\(prefix)\(loc.line):\(loc.column): \(severity.rawValue) [\(code.rawValue)]: \(message)\(hintPart)"
    }

    /// Formats `line:col: severity: message` compatible with `sbpl-convert` and VS Code extensions.
    public func formatVSCode(in source: LispSource) -> String {
        let loc = source.location(of: span).start
        return "\(loc.line):\(loc.column): \(severity.rawValue): \(message)"
    }

    public var description: String {
        "\(severity.rawValue) [\(code.rawValue)]: \(message)"
    }

    public static func from(_ lisp: LispDiagnostic) -> Self {
        let mapped: DiagnosticCode =
            switch lisp.code {
                case .unknownCharacter: .unknownCharacter
                case .unterminatedString: .unterminatedString
                case .unterminatedHashString: .unterminatedRawString
                case .invalidEscapeSequence: .invalidEscapeSequence
                case .invalidNumberLiteral: .invalidIntegerLiteral
                case .unexpectedEOF: .unexpectedEOF
                case .unterminatedBlockComment: .unterminatedComment
                case .invalidHexEscape: .invalidHexEscape
                case .inputTooLarge: .invalidForm
                case .expectedToken: .expectedToken
                case .expectedExpression: .expectedExpression
                case .expectedCloseDelimiter: .expectedCloseParen
                case .unexpectedCloseDelimiter, .invalidDottedPair, .nestingLimitExceeded: .unexpectedToken
                case .emptyFormDisallowed: .emptyListNotAllowed
                case .undefinedSymbol: .undefinedVariable
                case .arityMismatch: .missingArgument
                case .duplicateDefinition: .duplicateDefinition
                case .malformedSpecialForm, .invalidIdentifierPattern: .invalidForm
                case .unusedBinding: .unusedDefinition
            }
        let sev: Severity =
            switch lisp.severity {
                case .error: .error
                case .warning: .warning
                case .note: .note
            }
        return Self(severity: sev, code: mapped, message: lisp.message, span: lisp.span, hint: lisp.hint)
    }
}
