/// Typed error thrown by strict `AemiSeatbelt` parsing, compilation, or JSON conversion operations.
public struct SeatbeltError: Error, Sendable, Equatable, CustomStringConvertible {
    public let diagnostics: [SeatbeltDiagnostic]

    public init(_ diagnostics: [SeatbeltDiagnostic]) {
        self.diagnostics = diagnostics
    }

    public init(code: DiagnosticCode, message: String) {
        self.diagnostics = [SeatbeltDiagnostic(severity: .error, code: code, message: message)]
    }

    public var description: String {
        diagnostics.map(\.description).joined(separator: "\n")
    }
}
