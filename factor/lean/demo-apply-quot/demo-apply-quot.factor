! Factor Music Words -- factor.lean.demo-apply-quot: direct
! call of a quotation-typed slot.  Regression demo for the
! (exec-call) slice bug: the codomain taken from the function
! type stayed a slice, so the output-type comparison failed
! with "got Phrase, want Phrase" (companion Ch.3 §3.5; the
! Phrase form itself is covered by a translation test in
! lean-tests, this demo is the self-contained Rat form so
! its law and case verify without the music dependency).
USING: factor.lean.decl kernel locals math ;
IN: factor.lean.demo-apply-quot

LEAN-TYPES: { { "x" "Rat" } { "y" "Rat" } { "a" "Rat" } { "b" "Rat" }
              { "quot" "Rat → Rat" } } ;

:: apply-quot ( x quot -- y )
    x quot call( a -- b ) ;

LAWS: {
  H{ { "name" "law_applyQuot" }
     { "statement" "∀ (x : Rat) (q : Rat → Rat), applyQuot x q = q x" } }
} ;

CASES: {
  H{ { "name" "applyQuot-case" }
     { "lean" "applyQuot (3/2) (fun r => r * 2)" }
     { "factor" [ 3/2 [ 2 * ] apply-quot ] } }
} ;
