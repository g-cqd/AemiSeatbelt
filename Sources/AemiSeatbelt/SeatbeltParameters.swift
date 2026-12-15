/// Deterministic, deduplicating `-D KEY=VALUE` parameter table for injection-free Seatbelt compilation.
public struct SeatbeltParameters: Sendable, Hashable {
    public private(set) var bindings: [(name: String, value: String)] = []
    private var valuesByName: [String: String] = [:]
    private var namesByPrefixAndValue: [String: SBParam] = [:]
    private var countsByPrefix: [String: Int] = [:]

    public init() {}

    public subscript(param: SBParam) -> String? {
        get { valuesByName[param.name] }
        set {
            guard let newValue else { return }
            bind(param, to: newValue)
        }
    }

    public mutating func bind(_ param: SBParam, to value: String) {
        if valuesByName[param.name] == nil {
            bindings.append((param.name, value))
        } else if let idx = bindings.firstIndex(where: { $0.name == param.name }) {
            bindings[idx] = (param.name, value)
        }
        valuesByName[param.name] = value
    }

    /// Interns `value` under numbered parameter `<prefix><ordinal>` (e.g. `DR0`, `DR1`), reusing the same `SBParam` if
    /// `(prefix, value)` was already bound so zero user file paths ever appear inside the SBPL source text!
    public mutating func intern(_ value: String, prefix: String = "P") -> SBParam {
        let lookupKey = "\(prefix)\0\(value)"
        if let existing = namesByPrefixAndValue[lookupKey] { return existing }
        let current = countsByPrefix[prefix] ?? 0
        let next = SeatbeltProofs.nextParameterOrdinal(currentCount: Swift.min(current, 65_535))
        countsByPrefix[prefix] = next
        let param = SBParam("\(prefix)\(current)")
        namesByPrefixAndValue[lookupKey] = param
        bind(param, to: value)
        return param
    }

    public static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.valuesByName == rhs.valuesByName
            && lhs.bindings.map(\.name) == rhs.bindings.map(\.name)
    }

    public func hash(into hasher: inout Hasher) {
        for (name, value) in bindings {
            hasher.combine(name)
            hasher.combine(value)
        }
    }
}
