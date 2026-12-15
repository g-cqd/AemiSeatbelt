/// High-level category of a macOS `SandboxOperation`.
public enum OperationCategory: String, Codable, Sendable, Hashable, CaseIterable {
    case `default`
    case file
    case network
    case process
    case ipc
    case mach
    case sysctl
    case system
    case iokit
    case userPreference
    case device
    case syscall
    case other

    public var displayName: String {
        switch self {
            case .default: "Default"
            case .file: "File"
            case .network: "Network"
            case .process: "Process"
            case .ipc: "IPC"
            case .mach: "Mach"
            case .sysctl: "Sysctl"
            case .system: "System"
            case .iokit: "I/O Kit"
            case .userPreference: "User Preferences"
            case .device: "Device"
            case .syscall: "Syscall"
            case .other: "Other"
        }
    }
}
