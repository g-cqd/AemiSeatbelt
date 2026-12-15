// @dl:disable all -- canonical macOS XNU Seatbelt filter vocabulary table
/// Canonical macOS Seatbelt filter predicates (v1–v3), compatible with `sbpl-toolchain` and system `.sb` profiles.
public enum FilterType: String, Codable, Sendable, Hashable, CaseIterable {
    case literal
    case subpath
    case prefix
    case regex
    case path
    case homeSubpath = "home-subpath"
    case homeLiteral = "home-literal"
    case homePrefix = "home-prefix"
    case requireAll = "require-all"
    case requireAny = "require-any"
    case requireEntitlement = "require-entitlement"
    case requireNot = "require-not"
    case globalName = "global-name"
    case globalNamePrefix = "global-name-prefix"
    case localName = "local-name"
    case localNamePrefix = "local-name-prefix"
    case xpcServiceName = "xpc-service-name"
    case xpcServiceNamePrefix = "xpc-service-name-prefix"
    case `extension`
    case extensionClass = "extension-class"
    case fileMode = "file-mode"
    case vnodeType = "vnode-type"
    case deviceConformsTo = "device-conforms-to"
    case deviceMajor = "device-major"
    case deviceMinor = "device-minor"
    case iokitClass = "iokit-class"
    case iokitProperty = "iokit-property"
    case iokitUserClientClass = "iokit-user-client-class"
    case iokitRegistryEntryClass = "iokit-registry-entry-class"
    case iokitConnection = "iokit-connection"
    case kextBundleId = "kext-bundle-id"
    case infoType = "info-type"
    case notificationName = "notification-name"
    case preferenceDomain = "preference-domain"
    case appleeventDestination = "appleevent-destination"
    case targetSigningIdentifier = "target-signing-identifier"
    case targetCodeSignature = "target-code-signature"
    case target
    case sysctlName = "sysctl-name"
    case sysctlNamePrefix = "sysctl-name-prefix"
    case semaphoreName = "semaphore-name"
    case ipcPosixName = "ipc-posix-name"
    case ipcPosixNamePrefix = "ipc-posix-name-prefix"
    case signalNumber = "signal-number"
    case syscallNumber = "syscall-number"
    case macPolicyName = "mac-policy-name"
    case processAttribute = "process-attribute"
    case systemAttribute = "system-attribute"
    case socketDomain = "socket-domain"
    case socketType = "socket-type"
    case socketProtocol = "socket-protocol"
    case local
    case remote
    case localIp = "local-ip"
    case remoteIp = "remote-ip"
    case localPort = "local-port"
    case remotePort = "remote-port"
    case unixSocket = "unix-socket"
    case controlName = "control-name"
    case process
    case rightName = "right-name"
    case fsName = "fs-name"
    case mountRelative = "mount-relative"
    case storageClass = "storage-class"
    case storageClassExtension = "storage-class-extension"
    case randomDevice = "random-device"
    case debugMode = "debug-mode"
    case entitlementValue = "entitlement-value"
    case darwinNotification = "darwin-notification"
}
// @dl:enable all
