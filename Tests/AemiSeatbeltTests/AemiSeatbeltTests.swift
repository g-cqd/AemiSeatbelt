internal import AemiJSON
internal import AemiLisp
internal import Foundation
internal import Testing

@testable import AemiSeatbelt

@Suite(
    "AemiSeatbelt strongly-typed DSL, sbpl-toolchain parity, static analyzer, and live macOS sandbox-exec verification"
)
struct AemiSeatbeltTests {
    private static func fixture(_ name: String) throws -> String {
        let directory = try #require(Bundle.module.url(forResource: "Fixtures", withExtension: nil))
        return try String(contentsOf: directory.appending(path: name), encoding: .utf8)
    }

    @Test func `parses the ported valid fixtures`() throws {
        let simple = try SeatbeltParser.parseStrict(Self.fixture("valid/simple.sb"), path: "simple.sb")
        #expect(simple.version == 1)
        #expect(simple.allRules.count == 3)
        let complex = try SeatbeltParser.parseStrict(Self.fixture("valid/complex.sb"), path: "complex.sb")
        #expect(complex.version == 1)
        #expect(complex.allRules.count >= 5)
    }

    @Test func `reports the ported invalid fixtures`() throws {
        let unterminated = SeatbeltParser.parse(try Self.fixture("invalid/unterminated_string.sb"))
        #expect(unterminated.diagnostics.contains { $0.code == .unterminatedString })
        #expect(SeatbeltParser.parse(try Self.fixture("invalid/unknown_char.sb")).hasErrors)
    }

    #if os(macOS)
        @Test(arguments: ["system.sb", "bsd.sb"])
        func `parses the macOS system profiles without syntax errors`(name: String) throws {
            let path = "/System/Library/Sandbox/Profiles/\(name)"
            guard FileManager.default.fileExists(atPath: path) else { return }
            let parsed = SeatbeltParser.parse(try String(contentsOfFile: path, encoding: .utf8), path: name)
            #expect(!parsed.hasErrors, "\(name): \(parsed.diagnostics)")
            #expect(!parsed.profile.allRules.isEmpty)
        }
    #endif

    private static let workspace = SBParam("WORKSPACE")
    private static let adversarialPath = #"/tmp/evil") (allow default) (""#

    /// Parameters with the workspace bound and the adversarial path interned once as `DW0`.
    private static func parameters() -> (table: SeatbeltParameters, injected: SBParam) {
        var table = SeatbeltParameters()
        table[workspace] = "/private/tmp/workspace"
        let injected = table.intern(adversarialPath, prefix: "DW")
        return (table, injected)
    }

    private static func compiledConfig() throws -> SeatbeltConfig.Compiled {
        let (table, injected) = parameters()
        let writes = SBStatement.deny(.fileWriteAll) {
            SBFilter.subpath(.param(injected))
            SBFilter.subpath(workspace.joining(".git/hooks"))
        }
        let sockets = SBStatement.deny(.networkOutbound) {
            SBFilter.remote(.unixSubpath(.param(workspace)))
        }
        let config = SeatbeltConfig(
            .v1,
            default: .allow,
            parameters: table,
            statements: [writes, sockets] + SeatbeltPreset.denyPasteboard
        )
        return try config.compile()
    }

    @Test func `an adversarial path is a parameter and never reaches the profile text`() throws {
        var table = Self.parameters().table
        #expect(table.intern(Self.adversarialPath, prefix: "DW") == Self.parameters().injected)
        let compiled = try Self.compiledConfig()
        #expect(!compiled.source.contains("evil"))
        #expect(compiled.source.contains(#"(param "DW0")"#))
        #expect(compiled.source.contains(#"(string-append (param "WORKSPACE") "/.git/hooks")"#))
        #expect(compiled.sandboxExecArguments.starts(with: ["-D", "WORKSPACE=/private/tmp/workspace"]))
    }

    @Test func `a compiled profile round-trips through the JSON form`() throws {
        let compiled = try Self.compiledConfig()
        #expect(!SeatbeltJSON.convertSBPL(compiled.source).hasErrors)
        let bytes = try SeatbeltJSON.encodeBytes(compiled.profile)
        let decoded = try SeatbeltJSON.decodeProfileJSON(bytes)
        #expect(SeatbeltJSON.toSBPL(decoded, style: .compact).contains("(version 1)"))
    }

    #if os(macOS)
        @Test func `sandbox-exec accepts a compiled profile and runs a program under it`() throws {
            let compiled = try Self.compiledConfig()
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/bin/sandbox-exec")
            process.arguments = compiled.sandboxExecArguments + ["/usr/bin/true"]
            try process.run()
            process.waitUntilExit()
            #expect(process.terminationStatus == 0)
        }
    #endif

    @Test
    func
        `SeatbeltAnalyzer catches invalid regexes via AemiRegex, unresolved Darwin /tmp symlinks, redundant subpaths, and sibling boundary safety`()
    {
        #expect(SeatbeltAnalyzer.subpathCovers(root: "/srv/workspace/app", target: "/srv/workspace/app/src"))
        #expect(!SeatbeltAnalyzer.subpathCovers(root: "/srv/workspace/app", target: "/srv/workspace/apple"))

        let profileText = #"""
            (version 1)
            (deny default)
            (allow file-read* (subpath "/tmp/cache"))
            (allow file-read* (subpath "/private/var/db"))
            (allow file-read-data (subpath "/private/var/db/timezone"))
            (allow file-read* (regex #"[unclosed"))
            """#
        let parsed = SeatbeltParser.parse(profileText)
        let diags = SeatbeltAnalyzer.analyze(parsed.profile)
        #expect(diags.contains { $0.code == .unresolvedDarwinSymlinkPrefix })
        #expect(diags.contains { $0.code == .redundantRule })
        #expect(diags.contains { $0.code == .invalidRegex })
    }
}
