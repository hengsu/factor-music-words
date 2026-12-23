! Factor Music Words -- rests, delayed entries and canon.
!
! Split out of music.forms when a rest's pitch f had no place
! in the Lean bridge's Note model. The model now has
! pitch : Option Rat (none for a rest, ISSUES 15), so this
! vocabulary carries its own bridge declarations below and
! verifies as a whole; merging it back into music.forms is
! possible but not done (the duplicated (ratio^) would go).
!
!   canon       strict imitation: the same phrase enters voice after
!               voice at a fixed delay, at the unison or at a fixed
!               transposition interval (fifth, octave, ...).
!               A round is a canon at the unison.
USING: arrays combinators factor.lean.decl kernel locals math
    math.functions music sequences ;
IN: music.forms.rest

LEAN-TYPES: { { "dur" "Rat" } { "note" "Note" } { "?" "Bool" }
              { "phrase" "Phrase" } { "phrase'" "Phrase" }
              { "beats" "Rat" } { "delay" "Rat" }
              { "interval" "Rat" } { "k" "Nat" } { "n" "Nat" }
              { "voice" "Phrase" } { "voices" "List Phrase" }
              { "ratio" "Rat" } { "ratio^k" "Rat" } } ;

! --- rests and delay: the phrase model gains silence ---
! A rest is a note whose pitch is f; renderers skip it, but its
! duration still advances the voice's clock.
: rest-note ( dur -- note ) f swap 2array ;
: rest-note? ( note -- ? ) pitch not ;

:: delay-by ( phrase beats -- phrase' )
    beats zero? [ phrase ] [ beats rest-note 1array phrase seq ] if ;

<PRIVATE
! Duplicated from music.forms (three lines) so this vocabulary
! does not depend on the verified one and its Lean declarations.
: (ratio^) ( ratio k -- ratio^k )
    swap <array> 1 [ * ] reduce ;

:: (canon-voice) ( phrase delay interval k -- voice )
    phrase interval k (ratio^) up delay k * delay-by ;
PRIVATE>

! canon: voice k is the phrase transposed by interval^k and delayed
! by k * delay beats. interval 1 gives a round (canon at the unison);
! 3/2 gives a canon at the fifth, 2 at the octave.
:: canon ( phrase delay interval n -- voices )
    n <iota> [ [ phrase delay interval ] dip (canon-voice) ] map ;

! --- Lean bridge verification declarations ---
LAWS: {
  H{ { "name" "law_restNoteP_rest" }
     { "statement" "∀ (d : Rat), restNote? (restNote d) = true" } }
  H{ { "name" "law_restNoteP_note" }
     { "statement"
       "∀ (r d : Rat), restNote? (note r d) = false" } }
  H{ { "name" "law_delayBy_zero" }
     { "statement" "∀ (p : Phrase), delayBy p 0 = p" } }
  H{ { "name" "law_delayBy_totalDur" }
     { "statement"
       "∀ (p : Phrase) (b : Rat), b ≠ 0 → totalDur (delayBy p b) = b + totalDur p" }
     { "tactic"
       "intro p b hb\n  simp only [delayBy, if_neg hb]\n  rw [law_totalDur_seq, law_totalDur_singleton]\n  simp [restNote, dur]" } }
  H{ { "name" "law_transpose_rest" }
     { "statement"
       "∀ (d r : Rat), transposeNote (restNote d) r = restNote d" } }
  H{ { "name" "law_canon_length" }
     { "statement"
       "∀ (p : Phrase) (d i : Rat) (n : Nat), (canon p d i n).length = n" }
     { "tactic" "intro p d i n; simp [canon]" } }
  H{ { "name" "law_canon_zero" }
     { "statement" "∀ (p : Phrase) (d i : Rat), canon p d i 0 = []" } }
} ;

CASES: {
    H{ { "name" "rest-note-case" }
       { "lean" "restNote 3" }
       { "factor" [ 3 rest-note ] } }
    H{ { "name" "rest-note?-case" }
       { "lean" "restNote? (restNote 2)" }
       { "factor" [ 2 rest-note rest-note? ] } }
    H{ { "name" "sounding-case" }
       { "lean" "restNote? (note 1 2)" }
       { "factor" [ 1 2 note rest-note? ] } }
    H{ { "name" "delay-by-case" }
       { "lean" "(delayBy [⟨some 1, 1⟩] 3).map pitch" }
       { "shape" "list" }
       { "factor" [ { { 1 1 } } 3 delay-by [ pitch ] map ] } }
    H{ { "name" "delay-by-zero-case" }
       { "lean" "delayBy [⟨some 1, 1⟩, ⟨some (5/4), 1⟩] 0" }
       { "shape" "list" }
       { "factor" [ { { 1 1 } { 5/4 1 } } 0 delay-by ] } }
    H{ { "name" "canon-case" }
       { "lean" "canon [⟨some 1, 1⟩, ⟨some (5/4), 1⟩] 2 (3/2) 2" }
       { "factor" [ { { 1 1 } { 5/4 1 } } 2 3/2 2 canon ] } }
    H{ { "name" "canon-total-case" }
       { "lean" "(canon [⟨some 1, 1⟩, ⟨some (5/4), 1⟩] 2 1 2).map totalDur" }
       { "shape" "list" }
       { "factor"
         [ { { 1 1 } { 5/4 1 } } 2 1 2 canon [ total-dur ] map ] } }
} ;
