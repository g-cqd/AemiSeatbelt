internal import AemiJSON
internal import AemiLisp
internal import Foundation
internal import Testing

@testable import AemiSeatbelt

@Suite(
    "AemiSeatbelt strongly-typed DSL, sbpl-toolchain parity, static analyzer, and live macOS sandbox-exec verification"
)
struct AemiSeatbeltTests {
    @Test func `parses ported sbpl-toolchain valid and invalid fixtures plus real macOS system.sb and bsd.sb`() throws {
        let fixturesURL = try #require(Bundle.module.url(forResource: "Fixtures", withExtension: nil))
        let simple = try String(contentsOf: fixturesURL.appending(path: "valid/simple.sb"), encoding: .utf8)
        let complex = try String(contentsOf: fixturesURL.appending(path: "valid/complex.sb"), encoding: .utf8)
        let badChar = try String(contentsOf: fixturesURL.appending(path: "invalid/unknown_char.sb"), encoding: .utf8)
        let badStr = try String(
            contentsOf: fixturesURL.appending(path: "invalid/unterminated_string.sb"),
            encoding: .utf8
        )

        let pSimple = try SeatbeltParser.parseStrict(simple, path: "simple.sb")
        #expect(pSimple.version == 1)
        #expect(pSimple.allRules.count == 3)

        let pComplex = try SeatbeltParser.parseStrict(complex, path: "complex.sb")
        #expect(pComplex.version == 1)
        #expect(pComplex.allRules.count >= 5)

        let rBadStr = SeatbeltParser.parse(badStr)
        #expect(rBadStr.diagnostics.contains { $0.code == .unterminatedString })

        let rBadChar = SeatbeltParser.parse(badChar)
        #expect(rBadChar.hasErrors)

        #if os(macOS)
            for sysName in ["system.sb", "bsd.sb"] {
                let path = "/System/Library/Sandbox/Profiles/\(sysName)"
                guard FileManager.default.fileExists(atPath: path) else { continue }
                let text = try String(contentsOfFile: path, encoding: .utf8)
                let parsed = SeatbeltParser.parse(text, path: sysName)
                #expect(!parsed.hasErrors, "must parse \(sysName) without syntax errors: \(parsed.diagnostics)")
                #expect(!parsed.profile.allRules.isEmpty)
            }
        #endif
    }

    @Test
    func
        `declarative @SeatbeltBuilder DSL interns adversarial parameter paths, prevents injection, and executes under sandbox-exec`()
        throws
    {
        var params = SeatbeltParameters()
        let workspace = SBParam("WORKSPACE")
        let adversarialPath = #"/tmp/evil") (allow default) (""#
        params[workspace] = "/private/tmp/workspace"
        let injectedParam = params.intern(adversarialPath, prefix: "DW")
        #expect(params.intern(adversarialPath, prefix: "DW") == injectedParam)

        let config = SeatbeltConfig(.v1, default: .allow, parameters: params) {
            SBStatement.deny(.fileWriteAll) {
                SBFilter.subpath(.param(injectedParam))
                SBFilter.subpath(workspace.joining(".git/hooks"))
            }
            SBStatement.deny(.networkOutbound) {
                SBFilter.remote(.unixSubpath(.param(workspace)))
            }
            SeatbeltPreset.denyPasteboard
        }

        let compiled = try config.compile()
        #expect(!compiled.source.contains("evil"), "adversarial path never enters SBPL program text")
        #expect(compiled.source.contains(#"(param "DW0")"#))
        #expect(compiled.source.contains(#"(string-append (param "WORKSPACE") "/.git/hooks")"#))
        #expect(compiled.sandboxExecArguments.starts(with: ["-D", "WORKSPACE=/private/tmp/workspace"]))

        let jsonResult = SeatbeltJSON.convertSBPL(compiled.source)
        #expect(!jsonResult.hasErrors)
        let jsonBytes = try SeatbeltJSON.encodeBytes(compiled.profile)
        let decodedJSON = try SeatbeltJSON.decodeProfileJSON(jsonBytes)
        let regenerated = SeatbeltJSON.toSBPL(decodedJSON, style: .compact)
        #expect(regenerated.contains("(version 1)"))

        #if os(macOS)
            let proc = Process()
            proc.executableURL = URL(fileURLWithPath: "/usr/bin/sandbox-exec")
            proc.arguments = compiled.sandboxExecArguments + ["/usr/bin/true"]
            try proc.run()
            proc.waitUntilExit()
            #expect(proc.terminationStatus == 0)
        #endif
    }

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
