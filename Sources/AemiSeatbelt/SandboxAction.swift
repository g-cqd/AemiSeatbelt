/// Action taken when a macOS Seatbelt rule matches (`allow` or `deny`).
public enum SandboxAction: String, Codable, Sendable, Hashable, CaseIterable {
    case allow
    case deny

    public var sbplValue: String { rawValue }
}
