! Factor Music Words -- factor.lean.demo-dep: dependency demo
! for cross-vocabulary pull-in.  This vocabulary carries its
! own declarations; factor.lean.demo-user uses triple and
! verify-factor-vocab on the user alone pulls this file, its
! type environment, law and case in.
USING: factor.lean.decl kernel math ;
IN: factor.lean.demo-dep

LEAN-TYPES: { { "x" "Rat" } { "y" "Rat" } } ;

: triple ( x -- y ) dup dup + + ;

LAWS: { H{ { "name" "law_triple" }
           { "statement" "∀ (x : Rat), triple x = x + x + x" }
           { "tactic" "intro x\n  simp [triple, Rat.add_assoc]" } } } ;

CASES: { H{ { "name" "triple-case" } { "lean" "triple (3/2)" }
            { "factor" [ 3/2 triple ] } } } ;
