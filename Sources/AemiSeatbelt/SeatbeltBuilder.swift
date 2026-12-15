// @dl:disable near-clone -- Swift @resultBuilder requires concrete static methods on each distinct builder type
/// Result builder for composing Seatbelt statements and reusable `SeatbeltPreset`s inside `SeatbeltConfig`.
@resultBuilder
public enum SeatbeltBuilder {
    public static func buildBlock(_ components: [SBStatement]...) -> [SBStatement] {
        components.flatMap { $0 }
    }
    public static func buildExpression(_ statement: SBStatement) -> [SBStatement] { [statement] }
    public static func buildExpression(_ statements: [SBStatement]) -> [SBStatement] { statements }
    public static func buildExpression(_ rule: SBRule) -> [SBStatement] { [.rule(rule)] }
    public static func buildOptional(_ component: [SBStatement]?) -> [SBStatement] { component ?? [] }
    public static func buildEither(first component: [SBStatement]) -> [SBStatement] { component }
    public static func buildEither(second component: [SBStatement]) -> [SBStatement] { component }
    public static func buildArray(_ components: [[SBStatement]]) -> [SBStatement] { components.flatMap { $0 } }
}
// @dl:enable near-clone
