/// Battle-tested, composable macOS Seatbelt rule presets for CLI tools, compute workers, and sandboxed apps.
public enum SeatbeltPreset {
    /// Minimal Mach & POSIX services required for Swift/BSD developer tools under `(deny default)`.
    public static var developerProcessBase: [SBStatement] {
        [
            .allow(
                .processExec,
                .processFork,
                .signal,
                .sysctlRead,
                .processInfoAll,
                .fileReadMetadata,
                .pseudoTty,
                .ipcPosixSem,
                .ipcPosixShm,
                .systemFsctl
            ),
            .allow(.machLookup) {
                .globalName(
                    "com.apple.SystemConfiguration.configd",
                    "com.apple.SystemConfiguration.DNSConfiguration",
                    "com.apple.trustd",
                    "com.apple.trustd.agent",
                    "com.apple.SecurityServer",
                    "com.apple.securityd.xpc",
                    "com.apple.system.opendirectoryd.libinfo",
                    "com.apple.system.logger",
                    "com.apple.logd",
                    "com.apple.FSEvents",
                    "com.apple.CoreServices.coreservicesd",
                    "com.apple.lsd.mapdb",
                    "com.apple.distributed_notifications@Uv3",
                    "com.apple.bsd.dirhelper",
                    "com.apple.diagnosticd",
                    "com.apple.analyticsd"
                )
            },
            .allowRaw(
                ["file-write*", "file-ioctl"],
                filters: [
                    .literal("/dev/null", "/dev/zero", "/dev/tty", "/dev/ptmx", "/dev/dtracehelper"),
                    .regex(#"^/dev/ttys[0-9]+$"#, #"^/dev/fd/[0-9]+$"#)
                ]
            )
        ]
    }

    /// Local mDNSResponder Unix-socket access for DNS resolution when outbound network is restricted.
    public static var dnsResolution: [SBStatement] {
        [
            .allow(.networkOutbound) {
                .remote(.unixLiteral("/private/var/run/mDNSResponder"))
            }
        ]
    }

    /// Blocks background clipboard snooping via `pbpaste` / `NSPasteboard.general` (`com.apple.pasteboard.1`).
    public static var denyPasteboard: [SBStatement] {
        [
            .deny(.machLookup) {
                .globalName("com.apple.pasteboard.1")
            }
        ]
    }

    /// Zero-capability hermit compute sandbox (tested live against Xcode/system `python3`):
    /// - Zero `$HOME`, `/Users`, `/tmp`, or workspace reads
    /// - Zero filesystem writes anywhere
    /// - Zero network or Unix-socket access
    /// - `process-exec` restricted strictly to `runtimeRoot` (cannot spawn `/bin/sh` or external tools!)
    public static func hermitCompute(runtimeRoot: String, parameters: inout SeatbeltParameters) -> SeatbeltConfig {
        let canonicalRoot = SBStringExpr.canonicalDarwinPath(runtimeRoot)
        let rootParam = parameters.intern(canonicalRoot, prefix: "PY")

        // Collect ancestor directories of `canonicalRoot` (excluding `/` so `readdir("/")` stays blocked!)
        var ancestors: [SBStringExpr] = [.literal("/private"), .literal("/private/var")]
        var parts = canonicalRoot.split(separator: "/", omittingEmptySubsequences: true)
        while parts.count > 1 {
            parts.removeLast()
            let anc = "/" + parts.joined(separator: "/")
            ancestors.append(.literal(anc))
        }

        return SeatbeltConfig(.v1, default: .deny, parameters: parameters) {
            SBStatement.importProfile("dyld-support.sb")
            SBStatement.allow(.processExec) {
                SBFilter.subpath(.param(rootParam))
            }
            SBStatement.allow([.fileReadMetadata], filters: [.literal(ancestors)])
            SBStatement.allow(.fileReadAll, .fileTestExistence) {
                SBFilter.subpath(
                    "/Library/Apple",
                    "/System",
                    "/usr/lib",
                    "/usr/share",
                    "/private/var/db/timezone",
                    .param(rootParam)
                )
                SBFilter.literal("/dev/urandom", "/dev/random", "/dev/null")
            }
            SBStatement.allow(.fileMapExecutable) {
                SBFilter.subpath(
                    "/Library/Apple",
                    "/System/Library/Frameworks",
                    "/System/Library/PrivateFrameworks",
                    "/usr/lib",
                    .param(rootParam)
                )
            }
            SBStatement.allow(.sysctlRead)
            SBStatement.allow(.signal) { SBFilter.targetSelf }
        }
    }
}
