; id: nextParameterOrdinal
; claim: formal contract and trap-freedom proof for SeatbeltProofs.nextParameterOrdinal(currentCount:)
; expect: sat unsat unsat unsat unsat unsat
(set-logic QF_BV)
(declare-const |currentCount| (_ BitVec 64))

; obligation: nextParameterOrdinal_non_vacuity (preconditions of `SeatbeltProofs.nextParameterOrdinal(currentCount:)` are satisfiable (non-vacuous))
(push)
(assert (and (bvsge |currentCount| (_ bv0 64)) (bvslt |currentCount| (_ bv65536 64))))
(check-sat)
(pop)

; obligation: nextParameterOrdinal_trap-freedom_1 (checked `+` does not overflow)
(push)
(assert (and (and (bvsge |currentCount| (_ bv0 64)) (bvslt |currentCount| (_ bv65536 64))) (not (= (bvadd ((_ sign_extend 1) |currentCount|) ((_ sign_extend 1) (_ bv1 64))) ((_ sign_extend 1) ((_ extract 63 0) (bvadd ((_ sign_extend 1) |currentCount|) ((_ sign_extend 1) (_ bv1 64)))))))))
(check-sat)
(pop)

; obligation: nextParameterOrdinal_ensures_1 (postcondition `result == currentCount + 1` holds on all exit paths)
(push)
(assert (and (and (bvsge |currentCount| (_ bv0 64)) (bvslt |currentCount| (_ bv65536 64))) (not (= (bvadd |currentCount| (_ bv1 64)) (bvadd |currentCount| (_ bv1 64))))))
(check-sat)
(pop)

; obligation: nextParameterOrdinal_ensures_2 (postcondition `result > currentCount` holds on all exit paths)
(push)
(assert (and (and (bvsge |currentCount| (_ bv0 64)) (bvslt |currentCount| (_ bv65536 64))) (not (bvsgt (bvadd |currentCount| (_ bv1 64)) |currentCount|))))
(check-sat)
(pop)

; obligation: nextParameterOrdinal_ensures_3 (postcondition `result <= 65_536` holds on all exit paths)
(push)
(assert (and (and (bvsge |currentCount| (_ bv0 64)) (bvslt |currentCount| (_ bv65536 64))) (not (bvsle (bvadd |currentCount| (_ bv1 64)) (_ bv65536 64)))))
(check-sat)
(pop)

; obligation: nextParameterOrdinal_trap-freedom_2 (checked `+` does not overflow)
(push)
(assert (and (and (bvsge |currentCount| (_ bv0 64)) (bvslt |currentCount| (_ bv65536 64))) (not (= (bvadd ((_ sign_extend 1) |currentCount|) ((_ sign_extend 1) (_ bv1 64))) ((_ sign_extend 1) ((_ extract 63 0) (bvadd ((_ sign_extend 1) |currentCount|) ((_ sign_extend 1) (_ bv1 64)))))))))
(check-sat)
(pop)
