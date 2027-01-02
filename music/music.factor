! Factor Music Words -- core combinators.
!
! A small combinator library for composing music in Factor, in the
! spirit of Haskell's diagrams / composing-contracts style libraries:
! a piece is built by composing phrases with musically meaningful
! combinators, not by listing raw events.
!
! This vocabulary is the phrase model: a note is
! { pitch-ratio duration-in-beats }, exact rationals, and a
! phrase is an array of notes. A rest's pitch is f (see
! music.forms); in the Lean model pitch is Option Rat,
! none for a rest. Pitches are frequency ratios
! (just intonation), so no 12-tone grid is assumed: 1 is the tonic,
! 5/4 a just major third, 3/2 a perfect fifth, 2 an octave.
USING: arrays combinators factor.lean.decl kernel locals math sequences ;
IN: music

! Lean bridge declarations (Stage 6, design §12.3): the type
! environment, laws and differential cases for this vocabulary
! live here, so verify-factor-vocab "music" verifies it from
! the name alone.  LAWS:/CASES: are at the end of the file,
! after the definitions they mention.
LEAN-TYPES: { { "ratio" "Rat" } { "ratio/f" "Option Rat" }
              { "dur" "Rat" } { "factor" "Rat" }
              { "base" "Rat" } { "note" "Note" } { "phrase" "Phrase" }
              { "voices" "List Phrase" } { "freq" "Option Rat" }
              { "freqs" "List (Option Rat)" } } ;

! --- notes ---
: note ( ratio dur -- note ) 2array ;
: pitch ( note -- ratio/f ) first ;
: dur ( note -- dur ) second ;

! A rest (pitch f) transposes to itself, as in the
! Lean model where pitch is Option Rat.  Found by
! factor.prop (2027-01-02): f ratio * raised, so
! six laws failed on the Factor side whenever a
! generated phrase contained a rest.
:: transpose-note ( note ratio -- note' )
    note pitch dup [ ratio * ] when note dur 2array ;

:: stretch-note ( note factor -- note' )
    note pitch note dur factor * 2array ;

! --- combinators ---
! seq: play two phrases one after another.
: seq ( phrase phrase -- phrase' ) append ;

! par: overlay two phrases as separate voices.
: par ( phrase phrase -- voices ) 2array ;

! up: transpose a whole phrase by a frequency ratio.
: up ( phrase ratio -- phrase' ) [ transpose-note ] curry map ;

! augment: scale every duration in a phrase by a factor.
: augment ( phrase factor -- phrase' ) [ stretch-note ] curry map ;

! retro: play a phrase backwards (retrograde).
: retro ( phrase -- phrase' ) reverse ;

! --- measuring and rendering helpers ---
! A rest has no frequency: freq is f, as in the
! Lean model (Option Rat, none for a rest).  Same
! gap factor.prop found in transpose-note
! (2027-01-02); freqs therefore maps rests to f.
:: freq-of ( note base -- freq )
    note pitch dup [ base * >float ] when ;

: total-dur ( phrase -- dur ) 0 [ dur + ] reduce ;
: freqs ( phrase base -- freqs ) [ freq-of ] curry map ;

! --- Lean bridge verification declarations (Stage 6) ---
LEAN-PRELUDE-FILE: "music-lean-prelude.lean" ;

LAWS: {
  H{ { "name" "law_retro_retro" }
     { "statement" "∀ (p : Phrase), retro (retro p) = p" } }
  H{ { "name" "law_transposeNote_one" }
     { "statement" "∀ (n : Note), transposeNote n 1 = n" }
     { "tactic" "intro n\n  cases n with\n  | mk p d => cases p <;> simp [transposeNote, pitch, dur]" } }
  H{ { "name" "law_freqOf_rest" }
     { "statement" "∀ (d b : Rat), freqOf ⟨none, d⟩ b = none" } }
  H{ { "name" "law_stretchNote_one" }
     { "statement" "∀ (n : Note), stretchNote n 1 = n" } }
  H{ { "name" "law_totalDur_singleton" }
     { "statement" "∀ (n : Note), totalDur [n] = dur n" }
     { "tactic" "intro n\n  show (0 : Rat) + n.dur = n.dur\n  exact Rat.zero_add _" } }
  H{ { "name" "law_totalDur_seq" }
     { "statement" "∀ (a b : Phrase), totalDur (seq a b) = totalDur a + totalDur b" }
     { "tactic" "intro a b\n  have h : ∀ (p : Phrase) (s : Rat), List.foldl (fun acc n => acc + dur n) s p = s + totalDur p := by\n    intro p s\n    induction p generalizing s with\n    | nil => simp [totalDur, Rat.add_zero]\n    | cons n ns ih =>\n        show List.foldl (fun acc n => acc + dur n) (s + dur n) ns = s + totalDur (n :: ns)\n        rw [ih]\n        show (s + dur n) + totalDur ns = s + List.foldl (fun acc n => acc + dur n) (0 + dur n) ns\n        rw [ih, Rat.zero_add, Rat.add_assoc]\n  show List.foldl (fun acc n => acc + dur n) 0 (a ++ b) = totalDur a + totalDur b\n  rw [List.foldl_append, h, h, Rat.zero_add]" } }
  H{ { "name" "law_totalDur_up" }
     { "statement" "∀ (p : Phrase) (r : Rat), totalDur (up p r) = totalDur p" }
     { "tactic" "intro p r\n  have h : ∀ (q : Phrase) (t : Rat), List.foldl (fun acc n => acc + dur n) t q = t + totalDur q := by\n    intro q t\n    induction q generalizing t with\n    | nil => simp [totalDur, Rat.add_zero]\n    | cons n ns ih =>\n        show List.foldl (fun acc n => acc + dur n) (t + dur n) ns = t + totalDur (n :: ns)\n        rw [ih]\n        show (t + dur n) + totalDur ns = t + List.foldl (fun acc n => acc + dur n) (0 + dur n) ns\n        rw [ih, Rat.zero_add, Rat.add_assoc]\n  induction p with\n  | nil => rfl\n  | cons n ns ih =>\n      show totalDur (transposeNote n r :: up ns r) = totalDur (n :: ns)\n      show List.foldl (fun acc n => acc + dur n) (0 + dur (transposeNote n r)) (up ns r) = List.foldl (fun acc n => acc + dur n) (0 + dur n) ns\n      rw [h, h, ih]\n      rfl" } }
} ;

CASES: {
  H{ { "name" "totalDur" }
     { "lean" "totalDur [⟨some 1, 1⟩, ⟨some (9/8), 1⟩, ⟨some (5/4), 1⟩, ⟨some 1, 1⟩]" }
     { "factor" [ { { 1 1 } { 9/8 1 } { 5/4 1 } { 1 1 } } total-dur ] } }
  H{ { "name" "freqs" }
     { "lean" "freqs [⟨some 1, 1⟩, ⟨some (9/8), 1⟩, ⟨some (5/4), 1⟩, ⟨some 1, 1⟩] 1" }
     { "factor" [ { { 1 1 } { 9/8 1 } { 5/4 1 } { 1 1 } } 1 freqs ] } }
  H{ { "name" "freqsUp" }
     { "lean" "freqs (up [⟨some 1, 1⟩, ⟨some (9/8), 1⟩, ⟨some (5/4), 1⟩, ⟨some 1, 1⟩] (3/2)) 1" }
     { "factor" [ { { 1 1 } { 9/8 1 } { 5/4 1 } { 1 1 } } 3/2 up 1 freqs ] } }
  H{ { "name" "freqsRest" } { "laws" { "law_freqOf_rest" } }
     { "lean" "freqs [⟨none, 1⟩, ⟨some 1, 1⟩] 1" }
     { "shape" "list" }
     { "factor" [ { { f 1 } { 1 1 } } 1 freqs ] } }
  H{ { "name" "retroPitches" }
     { "lean" "(retro [⟨some 1, 1⟩, ⟨some (9/8), 1⟩, ⟨some (5/4), 1⟩, ⟨some 1, 1⟩]).map pitch" }
     { "factor" [ { { 1 1 } { 9/8 1 } { 5/4 1 } { 1 1 } } retro [ pitch ] map ] } }
  H{ { "name" "augmentTotal" }
     { "lean" "totalDur (augment [⟨some 1, 1⟩, ⟨some (9/8), 1⟩, ⟨some (5/4), 1⟩, ⟨some 1, 1⟩] (3/2))" }
     { "factor" [ { { 1 1 } { 9/8 1 } { 5/4 1 } { 1 1 } } 3/2 augment total-dur ] } }
  H{ { "name" "seqTotal" } { "laws" { "law_totalDur_seq" } }
     { "lean" "totalDur (seq [⟨some 1, 1⟩, ⟨some (9/8), 1⟩, ⟨some (5/4), 1⟩, ⟨some 1, 1⟩] [⟨some 1, 1⟩, ⟨some (9/8), 1⟩, ⟨some (5/4), 1⟩, ⟨some 1, 1⟩])" }
     { "factor" [ { { 1 1 } { 9/8 1 } { 5/4 1 } { 1 1 } } dup seq total-dur ] } }
  H{ { "name" "parTotals" }
     { "lean" "(par [⟨some 1, 1⟩, ⟨some (9/8), 1⟩, ⟨some (5/4), 1⟩, ⟨some 1, 1⟩] [⟨some 1, 1⟩, ⟨some (9/8), 1⟩, ⟨some (5/4), 1⟩, ⟨some 1, 1⟩]).map totalDur" }
     { "shape" "list" }
     { "factor" [ { { 1 1 } { 9/8 1 } { 5/4 1 } { 1 1 } } dup par [ total-dur ] map ] } }
  H{ { "name" "retroHead" }
     { "lean" "(retro [⟨some 1, 1⟩, ⟨some (9/8), 1⟩, ⟨some (5/4), 1⟩, ⟨some 1, 1⟩]).head!" }
     { "factor" [ { { 1 1 } { 9/8 1 } { 5/4 1 } { 1 1 } } retro first ] } }
  ! Law-instance cases (2027-01-02): each case names the law
  ! it instantiates under "laws"; rests and edge inputs first,
  ! since that is where model and implementation diverged.
  H{ { "name" "retroRetroRest" } { "laws" { "law_retro_retro" } }
     { "lean" "retro (retro [⟨some 1, 1⟩, ⟨none, 2⟩, ⟨some (5/4), 1⟩])" }
     { "shape" "list" }
     { "factor" [ { { 1 1 } { f 2 } { 5/4 1 } } retro retro ] } }
  H{ { "name" "transposeOneRest" }
     { "laws" { "law_transposeNote_one" } }
     { "lean" "transposeNote ⟨none, 2⟩ 1" }
     { "factor" [ { f 2 } 1 transpose-note ] } }
  H{ { "name" "stretchOneRest" } { "laws" { "law_stretchNote_one" } }
     { "lean" "augment [⟨none, 2⟩, ⟨some 1, 1⟩] 1" }
     { "shape" "list" }
     { "factor" [ { { f 2 } { 1 1 } } 1 augment ] } }
  H{ { "name" "totalDurSingletonRest" }
     { "laws" { "law_totalDur_singleton" } }
     { "lean" "totalDur [⟨none, 3/2⟩]" }
     { "factor" [ { { f 3/2 } } total-dur ] } }
  H{ { "name" "totalDurUpRest" } { "laws" { "law_totalDur_up" } }
     { "lean" "totalDur (up [⟨none, 2⟩, ⟨some 1, 1⟩] (3/2))" }
     { "factor" [ { { f 2 } { 1 1 } } 3/2 up total-dur ] } }
} ;
