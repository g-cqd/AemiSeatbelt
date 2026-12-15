; id: effectiveRuleAction
; claim: formal contract and trap-freedom proof for SeatbeltProofs.effectiveRuleAction(previousAction:candidateAction:candidateMatches:)
; expect: sat unsat unsat unsat unsat
(set-logic QF_BV)
(declare-const |previousAction| (_ BitVec 64))
(declare-const |candidateAction| (_ BitVec 64))
(declare-const |candidateMatches| (_ BitVec 64))

; obligation: effectiveRuleAction_non_vacuity (preconditions of `SeatbeltProofs.effectiveRuleAction(previousAction:candidateAction:candidateMatches:)` are satisfiable (non-vacuous))
(push)
(assert (and (bvsge |previousAction| (_ bv0 64)) (bvsle |previousAction| (_ bv1 64)) (bvsge |candidateAction| (_ bv0 64)) (bvsle |candidateAction| (_ bv1 64)) (bvsge |candidateMatches| (_ bv0 64)) (bvsle |candidateMatches| (_ bv1 64))))
(check-sat)
(pop)

; obligation: effectiveRuleAction_ensures_1 (postcondition `result >= 0` holds on all exit paths)
(push)
(assert (and (and (bvsge |previousAction| (_ bv0 64)) (bvsle |previousAction| (_ bv1 64)) (bvsge |candidateAction| (_ bv0 64)) (bvsle |candidateAction| (_ bv1 64)) (bvsge |candidateMatches| (_ bv0 64)) (bvsle |candidateMatches| (_ bv1 64))) (not (bvsge (ite (= |candidateMatches| (_ bv1 64)) |candidateAction| |previousAction|) (_ bv0 64)))))
(check-sat)
(pop)

; obligation: effectiveRuleAction_ensures_2 (postcondition `result <= 1` holds on all exit paths)
(push)
(assert (and (and (bvsge |previousAction| (_ bv0 64)) (bvsle |previousAction| (_ bv1 64)) (bvsge |candidateAction| (_ bv0 64)) (bvsle |candidateAction| (_ bv1 64)) (bvsge |candidateMatches| (_ bv0 64)) (bvsle |candidateMatches| (_ bv1 64))) (not (bvsle (ite (= |candidateMatches| (_ bv1 64)) |candidateAction| |previousAction|) (_ bv1 64)))))
(check-sat)
(pop)

; obligation: effectiveRuleAction_ensures_3 (postcondition `implies(candidateMatches == 0, result == previousAction)` holds on all exit paths)
(push)
(assert (and (and (bvsge |previousAction| (_ bv0 64)) (bvsle |previousAction| (_ bv1 64)) (bvsge |candidateAction| (_ bv0 64)) (bvsle |candidateAction| (_ bv1 64)) (bvsge |candidateMatches| (_ bv0 64)) (bvsle |candidateMatches| (_ bv1 64))) (not (=> (= |candidateMatches| (_ bv0 64)) (= (ite (= |candidateMatches| (_ bv1 64)) |candidateAction| |previousAction|) |previousAction|)))))
(check-sat)
(pop)

; obligation: effectiveRuleAction_ensures_4 (postcondition `implies(candidateMatches == 1, result == candidateAction)` holds on all exit paths)
(push)
(assert (and (and (bvsge |previousAction| (_ bv0 64)) (bvsle |previousAction| (_ bv1 64)) (bvsge |candidateAction| (_ bv0 64)) (bvsle |candidateAction| (_ bv1 64)) (bvsge |candidateMatches| (_ bv0 64)) (bvsle |candidateMatches| (_ bv1 64))) (not (=> (= |candidateMatches| (_ bv1 64)) (= (ite (= |candidateMatches| (_ bv1 64)) |candidateAction| |previousAction|) |candidateAction|)))))
(check-sat)
(pop)
