! Factor Music Words -- factor.lean.demo-user: uses triple
! from factor.lean.demo-dep.  verify-factor-vocab on this
! vocabulary alone pulls the dependency in (source, types,
! law and case), so nonuple verifies end to end.
USING: factor.lean.decl factor.lean.demo-dep kernel math ;
IN: factor.lean.demo-user

LEAN-TYPES: { { "x" "Rat" } { "y" "Rat" } } ;

: nonuple ( x -- y ) triple triple ;

LAWS: { H{ { "name" "law_nonuple" }
           { "statement" "∀ (x : Rat), nonuple x = x + x + x + x + x + x + x + x + x" }
           { "tactic" "intro x\n  simp [nonuple, triple, Rat.add_assoc]" } } } ;

CASES: { H{ { "name" "nonuple-case" } { "lean" "nonuple 2" }
            { "factor" [ 2 nonuple ] } } } ;
