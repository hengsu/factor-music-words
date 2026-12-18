! Factor Music Words -- factor.lean.demo-word: Route B demo
! (design §12.4).  quadruple is defined with V: and octuple
! with V:: (the locals form), their laws and cases attach
! with LAW:/CASE:, and verify-word checks each, translating
! the whole vocabulary (the naive dependency closure) but
! only that word's laws and cases.
USING: factor.lean.decl kernel math ;
IN: factor.lean.demo-word

LEAN-TYPES: { { "x" "Rat" } { "y" "Rat" } } ;

: double ( x -- y ) dup + ;

V: quadruple ( x -- y ) double double ;
LAW: H{ { "name" "law_quadruple" }
        { "statement" "∀ (x : Rat), quadruple x = x + x + x + x" }
        { "tactic" "intro x\n  simp [quadruple, double, Rat.add_assoc]" } } ;
CASE: H{ { "name" "quadruple-case" } { "lean" "quadruple (3/2)" }
         { "factor" [ 3/2 quadruple ] } } ;

V:: octuple ( x -- y ) x quadruple double ;
LAW: H{ { "name" "law_octuple" }
        { "statement" "∀ (x : Rat), octuple x = x + x + x + x + x + x + x + x" }
        { "tactic" "intro x\n  simp [octuple, quadruple, double, Rat.add_assoc]" } } ;
CASE: H{ { "name" "octuple-case" } { "lean" "octuple (3/2)" }
         { "factor" [ 3/2 octuple ] } } ;
