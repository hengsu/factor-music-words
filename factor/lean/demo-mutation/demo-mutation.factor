! Factor Music Words -- factor.lean.demo-mutation: set-nth
! and >>slot setters in the restricted functional-update
! model (ISSUES 10/11).  Every write below targets a value
! freshly constructed in the word (clone, new), so no caller
! alias can observe it, and the bridge versions every live
! alias inside the word: the dup'd stack alias in poke-fresh
! and alias-x, the bound local in bump-first/set-second, the
! conditional branch in maybe-poke, and the container element
! in box-poke.  The same writes on an input (poke in
! factor.lean.demo-unsupported) are reported by name instead:
! there the caller's alias observes the write in Factor, and
! a functional update would silently not be observed.
USING: accessors arrays classes.tuple combinators factor.lean.decl kernel
    locals math sequences ;
IN: factor.lean.demo-mutation

LEAN-TYPES: { { "xs" "List Rat" } { "ys" "List Rat" }
              { "elt" "Rat" } { "flag" "Bool" }
              { "p" "point" } { "q" "point" }
              { "v" "Int" } { "n" "Int" }
              { "s" "String" } { "t" "String" } } ;

TUPLE: point { x integer } { y integer } ;

:: poke-fresh ( xs -- ys )
    xs clone dup 99 0 rot set-nth ;

:: bump-first ( xs -- ys )
    xs clone :> ys
    ys first 1 + 0 ys set-nth
    ys ;

:: set-second ( xs elt -- ys )
    xs clone :> ys
    elt 1 ys set-nth
    ys ;

:: maybe-poke ( xs flag -- ys )
    xs clone :> ys
    flag [ 99 0 ys set-nth ] when
    ys ;

:: box-poke ( xs -- ys )
    xs clone :> ys
    ys 1array :> box
    99 0 ys set-nth
    box first ;

:: string-poke ( s -- t )
    s clone dup CHAR: z 0 rot set-nth ;

:: move-x ( p v -- q ) p clone v >>x ;

:: alias-x ( v -- n )
    point new dup v >>x drop x>> ;

:: make-point ( v -- q )
    point new v >>x 4 >>y ;

LAWS: {
  H{ { "name" "law_pokeFresh" }
     { "statement"
       "∀ (xs : List Rat), pokeFresh xs = List.set xs 0 99" } }
  H{ { "name" "law_setSecond" }
     { "statement"
       "∀ (xs : List Rat) (elt : Rat), setSecond xs elt = List.set xs 1 elt" } }
  H{ { "name" "law_maybePoke_true" }
     { "statement"
       "∀ (xs : List Rat), maybePoke xs true = List.set xs 0 99" } }
  H{ { "name" "law_maybePoke_false" }
     { "statement" "∀ (xs : List Rat), maybePoke xs false = xs" } }
  H{ { "name" "law_boxPoke" }
     { "statement"
       "∀ (xs : List Rat), boxPoke xs = List.set xs 0 99" }
     { "tactic" "intro xs; rfl" } }
  H{ { "name" "law_bumpFirst" }
     { "statement" "bumpFirst [1, 2] = [2, 2]" }
     { "tactic" "decide +kernel" } }
  H{ { "name" "law_moveX_x" }
     { "statement" "∀ (p : Point) (v : Int), (moveX p v).x = v" } }
  H{ { "name" "law_moveX_y" }
     { "statement" "∀ (p : Point) (v : Int), (moveX p v).y = p.y" } }
  H{ { "name" "law_aliasX" }
     { "statement" "∀ (v : Int), aliasX v = v" } }
  H{ { "name" "law_makePoint" }
     { "statement" "∀ (v : Int), makePoint v = ⟨v, 4⟩" } }
} ;

CASES: {
    H{ { "name" "poke-fresh-case" }
       { "lean" "pokeFresh [1, 2, 3]" }
       { "factor" [ { 1 2 3 } poke-fresh ] } }
    H{ { "name" "bump-first-case" }
       { "lean" "bumpFirst [10, 2, 3]" }
       { "factor" [ { 10 2 3 } bump-first ] } }
    H{ { "name" "set-second-case" }
       { "lean" "setSecond [1, 2, 3] 42" }
       { "factor" [ { 1 2 3 } 42 set-second ] } }
    H{ { "name" "maybe-poke-true-case" }
       { "lean" "maybePoke [1, 2] true" }
       { "shape" "list" }
       { "factor" [ { 1 2 } t maybe-poke ] } }
    H{ { "name" "maybe-poke-false-case" }
       { "lean" "maybePoke [1, 2] false" }
       { "shape" "list" }
       { "factor" [ { 1 2 } f maybe-poke ] } }
    H{ { "name" "box-poke-case" }
       { "lean" "boxPoke [1, 2, 3]" }
       { "factor" [ { 1 2 3 } box-poke ] } }
    H{ { "name" "string-poke-case" }
       { "lean" "unstr (stringPoke (str \"abc\"))" }
       { "factor" [ "abc" string-poke ] } }
    H{ { "name" "move-x-case" }
       { "lean" "moveX ⟨3, 4⟩ 9" }
       { "factor" [ 3 4 point boa 9 move-x tuple-slots ] } }
    H{ { "name" "alias-x-case" }
       { "lean" "aliasX 7" }
       { "factor" [ 7 alias-x ] } }
    H{ { "name" "make-point-case" }
       { "lean" "makePoint 5" }
       { "factor" [ 5 make-point tuple-slots ] } }
} ;
