// @dl:disable all -- diagnostic code table preserves 100% sbpl-toolchain L0xx/P0xx/S0xx/W0xx compatibility plus W008
/// Diagnostic codes compatible with `sbpl-toolchain` (`L0xx`, `P0xx`, `S0xx`, `W0xx`), extended with `W008` Darwin symlink checks.
public enum DiagnosticCode: String, Hashable, Sendable, Codable, CaseIterable {
    case unknownCharacter = "L001"
    case unterminatedString = "L002"
    case unterminatedRawString = "L003"
    case invalidEscapeSequence = "L004"
    case invalidIntegerLiteral = "L005"
    case unexpectedEOF = "L006"
    case unterminatedComment = "L007"
    case invalidHexEscape = "L008"

    case expectedToken = "P001"
    case expectedExpression = "P002"
    case expectedCloseParen = "P003"
    case unexpectedToken = "P004"
    case missingArgument = "P005"
    case tooManyArguments = "P006"
    case invalidForm = "P007"
    case emptyListNotAllowed = "P008"

    case undefinedVariable = "S001"
    case undefinedFunction = "S002"
    case typeMismatch = "S003"
    case invalidOperation = "S004"
    case invalidFilterType = "S005"
    case duplicateDefinition = "S006"
    case invalidVersion = "S007"
    case circularImport = "S008"
    case importNotFound = "S009"
    case invalidRegex = "S010"

    case unreachableCode = "W001"
    case deprecated = "W002"
    case redundantRule = "W003"
    case unusedDefinition = "W004"
    case unsafeOperation = "W005"
    case styleIssue = "W006"
    case unknownOperation = "W007"
    case unresolvedDarwinSymlinkPrefix = "W008"
}
// @dl:enable all
