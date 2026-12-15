// @dl:disable near-clone -- pure @Spec formal contract kernels share macro attribute syntax by design
internal import Contracts

/// Formally verified rule precedence, path-prefix boundary, and parameter-interning invariants for `AemiSeatbelt`.
public enum SeatbeltProofs {
    /// Models XNU Seatbelt specificity/last-matching-rule resolution (`0` = deny, `1` = allow):
    /// a matching specific rule overrides an earlier or wildcard rule; otherwise `previousAction` holds.
    @Proof(.realizes, .smt2("effectiveRuleAction"))
    @Spec(
        requires: [
            "previousAction >= 0", "previousAction <= 1",
            "candidateAction >= 0", "candidateAction <= 1",
            "candidateMatches >= 0", "candidateMatches <= 1"
        ],
        ensures: [
            "result >= 0",
            "result <= 1",
            "implies(candidateMatches == 0, result == previousAction)",
            "implies(candidateMatches == 1, result == candidateAction)"
        ]
    )
    public static func effectiveRuleAction(
        previousAction: Int,
        candidateAction: Int,
        candidateMatches: Int
    ) -> Int {
        candidateMatches == 1 ? candidateAction : previousAction
    }

    /// Proves that `subpath` matching never falsely accepts a sibling directory sharing a string prefix
    /// (e.g. `/Users/gc/app` must NOT match `/Users/gc/apple` where `nextCharIsSlash == 0` and `targetLen > rootLen`).
    @Proof(.realizes, .smt2("subpathBoundaryMatches"))
    @Spec(
        requires: [
            "rootLen >= 1", "rootLen <= 1_000_000",
            "targetLen >= 0", "targetLen <= 1_000_000",
            "hasPrefix >= 0", "hasPrefix <= 1",
            "rootIsSlash >= 0", "rootIsSlash <= 1",
            "nextCharIsSlash >= 0", "nextCharIsSlash <= 1"
        ],
        ensures: [
            "result >= 0",
            "result <= 1",
            "implies(hasPrefix == 0, result == 0)",
            "implies(targetLen < rootLen, result == 0)",
            "implies(rootIsSlash == 0 && targetLen > rootLen && nextCharIsSlash == 0, result == 0)"
        ]
    )
    public static func subpathBoundaryMatches(
        rootLen: Int,
        targetLen: Int,
        hasPrefix: Int,
        rootIsSlash: Int,
        nextCharIsSlash: Int
    ) -> Int {
        if hasPrefix == 0 || targetLen < rootLen { return 0 }
        if targetLen == rootLen || rootIsSlash == 1 { return 1 }
        return nextCharIsSlash == 1 ? 1 : 0
    }

    /// Monotonically allocates distinct `-D` parameter ordinals (`P0`, `P1`, ...) bounded below `65_536`.
    @Proof(.realizes, .smt2("nextParameterOrdinal"))
    @Spec(
        requires: ["currentCount >= 0", "currentCount < 65_536"],
        ensures: ["result == currentCount + 1", "result > currentCount", "result <= 65_536"]
    )
    public static func nextParameterOrdinal(currentCount: Int) -> Int {
        currentCount + 1
    }
}
// @dl:enable near-clone
