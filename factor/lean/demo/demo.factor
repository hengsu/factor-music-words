! Factor Music Words -- factor.lean.demo: a small declaration-bearing
! vocabulary demonstrating Stage 6 Route A (design §12.3).  The
! whole verification surface -- type environment, laws, cases --
! lives in this file; verify-factor-vocab "factor.lean.demo"
! runs L0/L1/L2 from the vocabulary name alone.
USING: factor.lean.decl kernel math sequences ;
IN: factor.lean.demo

LEAN-TYPES: { { "x" "Rat" } { "y" "Rat" }
              { "xs" "List Rat" } { "ys" "List Rat" } } ;

: double ( x -- y ) dup + ;
: positives ( xs -- ys ) [ 0 > ] filter ;

LAWS: { H{ { "name" "law_double" }
           { "statement" "∀ (x : Rat), double x = x + x" } } } ;

CASES: { H{ { "name" "double-case" } { "lean" "double (3/2)" }
            { "factor" [ 3/2 double ] } }
         H{ { "name" "positives-case" }
            { "lean" "positives [1, -2, 3, 0]" }
            { "shape" "list" }
            { "factor" [ { 1 -2 3 0 } positives ] } } } ;
