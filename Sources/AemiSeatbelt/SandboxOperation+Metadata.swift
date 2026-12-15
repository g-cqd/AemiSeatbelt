extension SandboxOperation {
    /// High-level category of this Seatbelt operation.
    public var category: OperationCategory {
        if self == .default { return .default }
        let raw = rawValue
        if raw.hasPrefix("file") { return .file }
        if raw.hasPrefix("network") { return .network }
        if raw.hasPrefix("process") || self == .signal { return .process }
        if raw.hasPrefix("ipc") { return .ipc }
        if raw.hasPrefix("mach") { return .mach }
        if raw.hasPrefix("sysctl") { return .sysctl }
        if raw.hasPrefix("syscall") { return .syscall }
        if raw.hasPrefix("system") { return .system }
        if raw.hasPrefix("iokit") { return .iokit }
        if raw.hasPrefix("user-preference") { return .userPreference }
        if raw.hasPrefix("device") { return .device }
        return .other
    }

    /// True if allowing this operation unconditionally poses an escape/privilege-escalation hazard (`W005`).
    public var isHighRiskWhenUnfiltered: Bool {
        switch self {
            case .default, .fileWriteAll, .processExec, .processExecAll, .machPrivAll, .machPrivHostPort,
                .machPrivTaskPort, .systemKextLoad, .systemPrivilege, .systemDebug, .nvramAll, .nvramSet:
                true
            default:
                false
        }
    }
}
