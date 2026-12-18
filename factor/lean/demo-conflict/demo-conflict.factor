! Factor Music Words -- factor.lean.demo-conflict: declares
! slot x as Int while its dependency factor.lean.demo-dep
! declares x as Rat.  verify-factor-vocab must report the
! type-environment conflict, not silently pick one side.
USING: factor.lean.decl factor.lean.demo-dep kernel math ;
IN: factor.lean.demo-conflict

LEAN-TYPES: { { "x" "Int" } { "y" "Rat" } } ;

: sextuple ( x -- y ) triple dup + ;

LAWS: { H{ { "name" "law_sextuple" }
           { "statement" "True" } } } ;

CASES: { H{ { "name" "sextuple-case" } { "lean" "sextuple 2" }
            { "factor" [ 2 sextuple ] } } } ;
