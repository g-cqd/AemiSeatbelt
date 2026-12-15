internal import AemiLisp
internal import AemiSeatbelt
internal import AemiText
internal import Foundation

/// Command-line tool for tokenizing SBPL files via `AemiLisp`.
@main
struct SBPLLexCLI {
    static func main() {
        let args = Array(CommandLine.arguments.dropFirst())
        guard let first = args.first else {
            printUsage()
            Foundation.exit(1)
        }
        switch first {
            case "-h", "--help":
                printUsage()
            case "-v", "--version":
                print("sbpl-lex 0.1.0 (AemiSeatbelt)")
            case "--stdin":
                var input = ""
                while let line = readLine(strippingNewline: false) { input += line }
                runLexer(text: input, path: "<stdin>")
            default:
                guard let contents = try? String(contentsOfFile: first, encoding: .utf8) else {
                    FileHandle.standardError.write(Data("Error: Cannot read file: \(first)\n".utf8))
                    Foundation.exit(1)
                }
                runLexer(text: contents, path: first)
        }
    }

    private static func runLexer(text: String, path: String) {
        let out = LispLexer.tokenize(text, path: path, dialect: .sbpl, includeTrivia: false)
        print("Tokens (\(out.tokens.count)):")
        for (idx, tok) in out.tokens.enumerated() {
            let loc = out.source.location(of: tok.span).start
            let preview = out.source.text(of: tok.span)
            print("\(idx)\t\(loc.line):\(loc.column)\t\(tok.kind)\t\(preview)")
        }
        for diag in out.diagnostics {
            FileHandle.standardError.write(Data((diag.format(in: out.source) + "\n").utf8))
        }
        if out.diagnostics.contains(where: { $0.severity == .error }) {
            Foundation.exit(1)
        }
    }

    private static func printUsage() {
        print(
            """
            Usage: sbpl-lex [OPTIONS] <FILE>
              -h, --help     Show help
              -v, --version  Show version
              --stdin        Read from standard input
            """
        )
    }
}
