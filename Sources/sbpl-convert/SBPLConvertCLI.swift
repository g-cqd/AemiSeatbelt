internal import AemiLisp
internal import AemiSeatbelt
internal import Foundation

/// Command-line tool for converting between SBPL and JSON or validating SBPL syntax/semantics.
@main
struct SBPLConvertCLI {
    private enum Command {
        case help
        case version
        case toJSON(String)
        case toSBPL(String)
        case check(String)
    }

    static func main() {
        switch parseCommand(Array(CommandLine.arguments.dropFirst())) {
            case .help:
                printUsage()
            case .version:
                print("sbpl-convert 0.1.0 (AemiSeatbelt)")
            case .toJSON(let path):
                toJSON(path: path)
            case .toSBPL(let path):
                toSBPL(path: path)
            case .check(let path):
                check(path: path)
        }
    }

    private static func parseCommand(_ args: [String]) -> Command {
        guard let sub = args.first else {
            printUsage()
            Foundation.exit(1)
        }
        switch sub {
            case "-h", "--help": return .help
            case "-v", "--version": return .version
            case "to-json":
                guard let file = args.dropFirst().first else { exitWithError("Error: Missing input file") }
                return .toJSON(file)
            case "to-sbpl":
                guard let file = args.dropFirst().first else { exitWithError("Error: Missing input file") }
                return .toSBPL(file)
            case "check":
                guard let file = args.dropFirst().first else { exitWithError("Error: Missing input file") }
                return .check(file)
            default:
                return .check(sub)
        }
    }

    private static func toJSON(path: String) {
        let text = readInput(path)
        let display = path == "-" ? "<stdin>" : path
        let result = SeatbeltJSON.convertSBPL(text, path: display)
        emitDiagnostics(result.diagnostics, in: LispSource(text, path: display))
        if let encoded = try? SeatbeltJSON.encodeString(result.profile) {
            print(encoded)
        }
        if result.hasErrors { Foundation.exit(1) }
    }

    private static func toSBPL(path: String) {
        let text = readInput(path)
        guard let json = try? SeatbeltJSON.decodeProfileJSON(Array(text.utf8)) else {
            exitWithError("Error: Invalid ProfileJSON payload")
        }
        print(SeatbeltJSON.toSBPL(json, style: .pretty))
    }

    private static func check(path: String) {
        let text = readInput(path)
        let display = path == "-" ? "<stdin>" : path
        let result = SeatbeltJSON.convertSBPL(text, path: display)
        let source = LispSource(text, path: display)
        emitDiagnostics(result.diagnostics, in: source)
        let errors = result.diagnostics.filter { $0.severity == .error }.count
        let warnings = result.diagnostics.filter { $0.severity == .warning }.count
        if path != "-" {
            print(
                errors == 0 && warnings == 0
                    ? "\(display): No issues found" : "\(display): \(errors) error(s), \(warnings) warning(s)"
            )
        }
        if errors > 0 { Foundation.exit(1) }
    }

    private static func readInput(_ path: String) -> String {
        if path == "-" {
            var input = ""
            while let line = readLine(strippingNewline: false) { input += line }
            return input
        }
        guard let contents = try? String(contentsOfFile: path, encoding: .utf8) else {
            exitWithError("Error: Cannot read file: \(path)")
        }
        return contents
    }

    private static func emitDiagnostics(_ diags: [SeatbeltDiagnostic], in source: LispSource) {
        for d in diags {
            FileHandle.standardError.write(Data((d.formatVSCode(in: source) + "\n").utf8))
        }
    }

    private static func exitWithError(_ msg: String) -> Never {
        FileHandle.standardError.write(Data((msg + "\n").utf8))
        Foundation.exit(1)
    }

    private static func printUsage() {
        print(
            """
            Usage: sbpl-convert <COMMAND> [FILE]
              to-json <FILE>    Convert SBPL file to JSON
              to-sbpl <FILE>    Convert JSON file to SBPL
              check <FILE>      Validate SBPL syntax and semantics
              -h, --help        Show help
              -v, --version     Show version
            """
        )
    }
}
