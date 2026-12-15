public import AemiLisp

/// JSON-serializable representation of a Seatbelt profile (compatible with `sbpl-toolchain` and `sbpl-convert`).
public struct ProfileJSON: Codable, Sendable, Hashable {
    public struct Definition: Codable, Sendable, Hashable {
        public var name: String
        public var value: LispValue

        public init(name: String, value: LispValue) {
            self.name = name
            self.value = value
        }
    }

    public struct Filter: Codable, Sendable, Hashable {
        public var type: String
        public var values: [LispValue]?
        public var filters: [Filter]?

        public init(type: String, values: [LispValue]? = nil, filters: [Filter]? = nil) {
            self.type = type
            self.values = values
            self.filters = filters
        }
    }

    public struct Rule: Codable, Sendable, Hashable {
        public var action: String
        public var operations: [String]
        public var filters: [Filter]?

        public init(action: String, operations: [String], filters: [Filter]? = nil) {
            self.action = action
            self.operations = operations
            self.filters = filters
        }
    }

    public var version: Int?
    public var debugMode: String?
    public var imports: [String]?
    public var definitions: [Definition]?
    public var rules: [Rule]?

    public init(
        version: Int? = nil,
        debugMode: String? = nil,
        imports: [String]? = nil,
        definitions: [Definition]? = nil,
        rules: [Rule]? = nil
    ) {
        self.version = version
        self.debugMode = debugMode
        self.imports = imports
        self.definitions = definitions
        self.rules = rules
    }
}
