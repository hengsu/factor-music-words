! Factor Music Words -- factor.lean.demo-combinators: the
! tri family (tri / tri* / tri@), bi*, literal spread and
! 2dip / 3dip templates.  Each word combines its branch
! results with distinct coefficients, so a permuted branch
! order would change both the law's right-hand side and the
! asymmetric case value.  Variable quotations stay
! untranslated and are reported by name (see lean-tests).
USING: combinators factor.lean.decl kernel math ;
IN: factor.lean.demo-combinators

LEAN-TYPES: { { "x" "Rat" } { "y" "Rat" } { "z" "Rat" }
              { "w" "Rat" } { "v" "Rat" } } ;

: tri-sum ( x -- y ) [ 1 + ] [ 2 * ] [ 3 * ] tri + + ;

: tri-star ( x y z -- w ) [ 2 * ] [ 3 * ] [ 5 * ] tri* + + ;

: tri-at ( x y z -- w ) [ 10 + ] tri@ + + ;

: bi-star ( x y -- z ) [ 2 * ] [ 3 * ] bi* + ;

: spread-sum ( x y -- z ) { [ 2 * ] [ 3 * ] } spread + ;

: dip2 ( x y z -- w ) [ 2 * ] 2dip [ 3 * ] dip + + ;

: dip3 ( x y z w -- v ) [ 2 * ] 3dip [ 3 * ] 2dip [ 5 * ] dip + + + ;

LAWS: {
  H{ { "name" "law_triSum" }
     { "statement" "∀ (x : Rat), triSum x = (x + 1) + ((x * 2) + (x * 3))" } }
  H{ { "name" "law_triStar" }
     { "statement" "∀ (x y z : Rat), triStar x y z = (x * 2) + ((y * 3) + (z * 5))" } }
  H{ { "name" "law_triAt" }
     { "statement" "∀ (x y z : Rat), triAt x y z = (x + 10) + ((y + 10) + (z + 10))" } }
  H{ { "name" "law_biStar" }
     { "statement" "∀ (x y : Rat), biStar x y = (x * 2) + (y * 3)" } }
  H{ { "name" "law_spreadSum" }
     { "statement" "∀ (x y : Rat), spreadSum x y = (x * 2) + (y * 3)" } }
  H{ { "name" "law_dip2" }
     { "statement" "∀ (x y z : Rat), dip2 x y z = (x * 2) + ((y * 3) + z)" } }
  H{ { "name" "law_dip3" }
     { "statement" "∀ (x y z w : Rat), dip3 x y z w = (x * 2) + ((y * 3) + ((z * 5) + w))" } }
} ;

CASES: {
  H{ { "name" "triSum-case" } { "lean" "triSum 10" }
     { "factor" [ 10 tri-sum ] } }
  H{ { "name" "triStar-case" } { "lean" "triStar 1 10 100" }
     { "factor" [ 1 10 100 tri-star ] } }
  H{ { "name" "triAt-case" } { "lean" "triAt 1 10 100" }
     { "factor" [ 1 10 100 tri-at ] } }
  H{ { "name" "biStar-case" } { "lean" "biStar 10 100" }
     { "factor" [ 10 100 bi-star ] } }
  H{ { "name" "spreadSum-case" } { "lean" "spreadSum 10 100" }
     { "factor" [ 10 100 spread-sum ] } }
  H{ { "name" "dip2-case" } { "lean" "dip2 1 10 100" }
     { "factor" [ 1 10 100 dip2 ] } }
  H{ { "name" "dip3-case" } { "lean" "dip3 1 10 100 1000" }
     { "factor" [ 1 10 100 1000 dip3 ] } }
} ;
