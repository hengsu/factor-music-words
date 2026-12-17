! Factor Music Words -- factor.lean.demo-unsupported: a vocabulary
! whose word is outside the Lean bridge subset (set-nth mutates).
! verify-factor-vocab must report the word by name instead of
! mistranslating it (design §12.6 acceptance 4).
USING: factor.lean.decl kernel sequences ;
IN: factor.lean.demo-unsupported

LEAN-TYPES: { { "xs" "List Rat" } { "ys" "List Rat" } } ;

: poke ( xs -- ys ) dup 99 0 rot set-nth ;
