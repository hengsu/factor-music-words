! Factor Music Words -- factor.lean.demo-unsupported: a vocabulary
! whose word is outside the Lean bridge subset: poke writes
! to its input, which the caller may alias, so the restricted
! functional-update model (ISSUES 10/11) reports it by name
! instead of mistranslating it (design §12.6 acceptance 4).
! The clone-first form verifies in factor.lean.demo-mutation.
USING: factor.lean.decl kernel sequences ;
IN: factor.lean.demo-unsupported

LEAN-TYPES: { { "xs" "List Rat" } { "ys" "List Rat" } } ;

: poke ( xs -- ys ) dup 99 0 rot set-nth ;
