// @dl:disable near-clone -- Swift @resultBuilder requires concrete static methods on each distinct builder type
/// Result builder for composing `SBFilter` predicates inside `allow`, `deny`, `requireAll`, and `requireAny` blocks.
@resultBuilder
public enum SBFilterBuilder {
    public static func buildBlock(_ components: [SBFilter]...) -> [SBFilter] {
        components.flatMap { $0 }
    }
    public static func buildExpression(_ filter: SBFilter) -> [SBFilter] { [filter] }
    public static func buildExpression(_ filters: [SBFilter]) -> [SBFilter] { filters }
    public static func buildOptional(_ component: [SBFilter]?) -> [SBFilter] { component ?? [] }
    public static func buildEither(first component: [SBFilter]) -> [SBFilter] { component }
    public static func buildEither(second component: [SBFilter]) -> [SBFilter] { component }
    public static func buildArray(_ components: [[SBFilter]]) -> [SBFilter] { components.flatMap { $0 } }
}
// @dl:enable near-clone
