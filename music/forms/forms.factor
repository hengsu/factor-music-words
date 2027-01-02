! Factor Music Words -- formatters for fixed musical forms.
!
! A formatter is a higher-order combinator: give it thematic material
! and it assembles a complete piece in a classical fixed form. The
! patterns implemented here are the standard textbook schemes:
!
!   canon       strict imitation: the same phrase enters voice after
!               voice at a fixed delay, at the unison or at a fixed
!               transposition interval (fifth, octave, ...).
!               A round is a canon at the unison.
!   rondo       ABACA, ABACABA, ... : a refrain returns after every
!               episode. `rondo` takes the refrain and the array of
!               episodes and interleaves them.
!   ternary     ABA: statement, contrast, return (da capo).
!   binary      AABB: two sections, each repeated.
!   variations  theme, then one variation per quotation given.
!   ostinato    a short bass repeated to cover the melody, as in a
!               passacaglia or chaconne (ground bass).
!   steps       a sequence: a phrase repeated, transposed by a fixed
!               ratio at every repetition.
!
! Forms are built from the `music` vocabulary's phrases, so every
! formatter composes freely with seq / par / up / augment / retro.
!
! The declarations, laws and differential cases below are
! checked by verify-factor-vocab (see docs/proof-companion/,
! chapter 7). The rest-touching formatters -- rest-note,
! rest-note?, delay-by and canon -- were split into
! music.forms.rest on 2026-12-20, when a rest's pitch f had
! no place in the Lean bridge's Note model, and merged back
! here on 2026-12-24, after the model gained
! pitch : Option Rat (none for a rest, ISSUES 15).
USING: arrays combinators factor.lean.decl kernel locals math
    math.functions music sequences ;
IN: music.forms

LEAN-TYPES: { { "n" "Nat" } { "k" "Nat" } { "ratio" "Rat" }
              { "ratio^k" "Rat" } { "refrain" "Phrase" }
              { "episodes" "List Phrase" } { "a" "Phrase" }
              { "b" "Phrase" } { "theme" "Phrase" }
              { "quots" "List (Phrase → Phrase)" }
              { "bass" "Phrase" } { "melody" "Phrase" }
              { "step" "Rat" } { "dur" "Rat" } { "note" "Note" }
              { "?" "Bool" } { "phrase" "Phrase" }
              { "phrase'" "Phrase" } { "beats" "Rat" }
              { "delay" "Rat" } { "interval" "Rat" }
              { "voice" "Phrase" } { "voices" "List Phrase" } } ;

! --- rests and delay: the phrase model gains silence ---
! A rest is a note whose pitch is f; renderers skip it, but its
! duration still advances the voice's clock.
: rest-note ( dur -- note ) f swap 2array ;
: rest-note? ( note -- ? ) pitch not ;

:: delay-by ( phrase beats -- phrase' )
    beats zero? [ phrase ] [ beats rest-note 1array phrase seq ] if ;

! --- repetition ---
:: rep ( phrase n -- phrase' )
    n [ phrase ] replicate concat ;

<PRIVATE
: (ratio^) ( ratio k -- ratio^k )
    swap <array> 1 [ * ] reduce ;

:: (canon-voice) ( phrase delay interval k -- voice )
    phrase interval k (ratio^) up delay k * delay-by ;
PRIVATE>

! --- the formatters ---

! canon: voice k is the phrase transposed by interval^k and delayed
! by k * delay beats. interval 1 gives a round (canon at the unison);
! 3/2 gives a canon at the fifth, 2 at the octave.
:: canon ( phrase delay interval n -- voices )
    n <iota> [ [ phrase delay interval ] dip (canon-voice) ] map ;

! rondo: refrain, then each episode followed by the refrain.
! { B C } gives ABACA; { B C B } gives ABACABA (sonata rondo).
:: rondo ( refrain episodes -- phrase )
    episodes empty? [ refrain ]
    [ refrain episodes first seq
      refrain episodes rest rondo seq ] if ;

:: ternary ( a b -- phrase )
    a b seq a seq ;

: binary ( a b -- phrase )
    [ 2 rep ] bi@ seq ;

! variations: the theme, then the theme transformed by each
! quotation in turn.
:: variations ( theme quots -- phrase )
    theme 1array quots [ theme swap call( a -- b ) ] map append concat ;

! ostinato: the bass is repeated as many times as its length needs
! to cover the melody; the two are overlaid as voices.
:: ostinato ( bass melody -- voices )
    bass melody total-dur bass total-dur / ceiling rep melody par ;

! steps: a melodic sequence -- the phrase repeated n times, the
! k-th repetition transposed by step^k.
:: steps ( phrase step n -- phrase' )
    n <iota> [ phrase swap step swap (ratio^) up ] map concat ;

! --- laws and differential cases (Lean bridge) ---

LAWS: {
  H{ { "name" "law_rondo_empty" }
     { "statement" "∀ (r : Phrase), rondo r [] = r" } }
  H{ { "name" "law_rondo_length" }
     { "statement" "∀ (r : Phrase) (es : List Phrase), (rondo r es).length = r.length * (es.length + 1) + (es.map List.length).sum" }
     { "tactic" "intro r es\n  induction es with\n  | nil => simp [rondo, seq]\n  | cons e es ih => simp [rondo, seq, ih, Nat.mul_succ, Nat.succ_mul]; omega" } }
  H{ { "name" "law_ternary_totalDur" }
     { "statement" "∀ (a b : Phrase), totalDur (ternary a b) = totalDur a + totalDur b + totalDur a" }
     { "tactic" "intro a b\n  simp only [ternary]\n  rw [law_totalDur_seq, law_totalDur_seq, Rat.add_assoc]" } }
  H{ { "name" "law_binary_unfold" }
     { "statement" "∀ (a b : Phrase), binary a b = seq (seq a a) (seq b b)" } }
  H{ { "name" "law_rep_length" }
     { "statement" "∀ (p : Phrase) (n : Nat), (rep p n).length = p.length * n" }
     { "tactic" "intro p n\n  induction n with\n  | zero => simp [rep]\n  | succ n ih => simp [rep, List.replicate_succ, ih, Nat.mul_succ, Nat.add_comm, Nat.mul_comm]" } }
  H{ { "name" "law_ostinato_voices" }
     { "statement" "∀ (b m : Phrase), (ostinato b m).length = 2" } }
  H{ { "name" "law_steps_length" }
     { "statement" "∀ (p : Phrase) (s : Rat) (n : Nat), (steps p s n).length = p.length * n" }
     { "tactic" "intro p s n\n  have h : ∀ (l : List Nat), (List.map (fun _ => p.length) l).sum = p.length * l.length := by\n    intro l\n    induction l with\n    | nil => simp\n    | cons x xs ih => simp [ih, Nat.mul_succ, Nat.add_comm]\n  simp only [steps, List.length_flatten, List.map_map]\n  have h2 : (List.map (List.length ∘ fun x => up p (ratioPow s x)) (List.range n))\n      = List.map (fun _ => p.length) (List.range n) := by\n    apply List.map_congr_left\n    intro x _\n    simp [up]\n  rw [h2, h]\n  simp" } }
  H{ { "name" "law_variations_length" }
     { "statement" "∀ (t : Phrase) (qs : List (Phrase → Phrase)), (variations t qs).length = t.length + (qs.map (fun q => (q t).length)).sum" }
     { "tactic" "intro t qs\n  simp [variations, List.length_flatten, List.map_map, Function.comp_def]" } }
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
  H{ { "name" "rondoPitches" }
     { "lean" "(rondo [⟨some 1, 2⟩] [[⟨some (9/8), 1⟩], [⟨some (5/4), 3⟩, ⟨some (3/2), 1⟩]]).map pitch" }
     { "factor" [ { { 1 2 } } { { { 9/8 1 } } { { 5/4 3 } { 3/2 1 } } } rondo [ pitch ] map ] } }
  H{ { "name" "ternaryDurs" }
     { "lean" "(ternary [⟨some 1, 2⟩, ⟨some (9/8), 1⟩] [⟨some (5/4), 3⟩]).map dur" }
     { "factor" [ { { 1 2 } { 9/8 1 } } { { 5/4 3 } } ternary [ dur ] map ] } }
  H{ { "name" "binaryPitches" }
     { "lean" "(binary [⟨some 1, 2⟩] [⟨some (9/8), 1⟩, ⟨some (5/4), 1⟩]).map pitch" }
     { "factor" [ { { 1 2 } } { { 9/8 1 } { 5/4 1 } } binary [ pitch ] map ] } }
  H{ { "name" "repTotal" }
     { "lean" "totalDur (rep [⟨some 1, 2⟩, ⟨some (9/8), 1⟩] 3)" }
     { "factor" [ { { 1 2 } { 9/8 1 } } 3 rep total-dur ] } }
  H{ { "name" "variationsPitches" }
     { "lean" "(variations [⟨some 1, 2⟩, ⟨some (5/4), 1⟩] [retro, fun p => up p 2]).map pitch" }
     { "factor" [ { { 1 2 } { 5/4 1 } } { [ retro ] [ 2 up ] } variations [ pitch ] map ] } }
  H{ { "name" "ostinatoTotals" }
     { "lean" "(ostinato [⟨some 1, 2⟩] [⟨some 1, 5⟩, ⟨some (9/8), 1⟩]).map totalDur" }
     { "shape" "list" }
     { "factor" [ { { 1 2 } } { { 1 5 } { 9/8 1 } } ostinato [ total-dur ] map ] } }
  H{ { "name" "stepsPitches" }
     { "lean" "(steps [⟨some 1, 2⟩, ⟨some (5/4), 1⟩] (3/2) 3).map pitch" }
     { "factor" [ { { 1 2 } { 5/4 1 } } 3/2 3 steps [ pitch ] map ] } }
  H{ { "name" "rest-note-case" }
     { "lean" "restNote 3" }
     { "factor" [ 3 rest-note ] } }
  H{ { "name" "rest-note?-case" } { "laws" { "law_restNoteP_rest" } }
     { "lean" "restNote? (restNote 2)" }
     { "factor" [ 2 rest-note rest-note? ] } }
  H{ { "name" "sounding-case" } { "laws" { "law_restNoteP_note" } }
     { "lean" "restNote? (note 1 2)" }
     { "factor" [ 1 2 note rest-note? ] } }
  H{ { "name" "delay-by-case" }
     { "lean" "(delayBy [⟨some 1, 1⟩] 3).map pitch" }
     { "shape" "list" }
     { "factor" [ { { 1 1 } } 3 delay-by [ pitch ] map ] } }
  H{ { "name" "delay-by-zero-case" } { "laws" { "law_delayBy_zero" } }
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
  ! Law-instance cases (2027-01-02), as in music.factor.
  H{ { "name" "rondoEmptyRest" } { "laws" { "law_rondo_empty" } }
     { "lean" "rondo [⟨none, 2⟩] []" }
     { "shape" "list" }
     { "factor" [ { { f 2 } } { } rondo ] } }
  H{ { "name" "rondoLengthRest" } { "laws" { "law_rondo_length" } }
     { "lean" "(rondo [⟨some 1, 2⟩] [[⟨none, 1⟩, ⟨some (9/8), 1⟩]]).length" }
     { "factor" [ { { 1 2 } } { { { f 1 } { 9/8 1 } } } rondo length ] } }
  H{ { "name" "ternaryTotalRest" }
     { "laws" { "law_ternary_totalDur" } }
     { "lean" "totalDur (ternary [⟨none, 2⟩] [⟨some 1, 1⟩])" }
     { "factor" [ { { f 2 } } { { 1 1 } } ternary total-dur ] } }
  H{ { "name" "binaryUnfoldRest" } { "laws" { "law_binary_unfold" } }
     { "lean" "binary [⟨none, 2⟩] [⟨some 1, 1⟩]" }
     { "shape" "list" }
     { "factor" [ { { f 2 } } dup seq { { 1 1 } } dup seq seq ] } }
  H{ { "name" "repLengthZero" } { "laws" { "law_rep_length" } }
     { "lean" "(rep [⟨none, 2⟩, ⟨some 1, 1⟩] 0).length" }
     { "factor" [ { { f 2 } { 1 1 } } 0 rep length ] } }
  H{ { "name" "ostinatoVoicesRest" }
     { "laws" { "law_ostinato_voices" } }
     { "lean" "(ostinato [⟨none, 2⟩] [⟨some 1, 5⟩]).length" }
     { "factor" [ { { f 2 } } { { 1 5 } } ostinato length ] } }
  H{ { "name" "stepsLengthZero" } { "laws" { "law_steps_length" } }
     { "lean" "(steps [⟨none, 2⟩] (3/2) 0).length" }
     { "factor" [ { { f 2 } } 3/2 0 steps length ] } }
  H{ { "name" "variationsLengthEmpty" }
     { "laws" { "law_variations_length" } }
     { "lean" "(variations [⟨none, 2⟩, ⟨some 1, 1⟩] []).length" }
     { "factor" [ { { f 2 } { 1 1 } } { } variations length ] } }
  H{ { "name" "delayByTotalRest" }
     { "laws" { "law_delayBy_totalDur" } }
     { "lean" "totalDur (delayBy [⟨none, 1⟩, ⟨some 1, 1⟩] 3)" }
     { "factor" [ { { f 1 } { 1 1 } } 3 delay-by total-dur ] } }
  H{ { "name" "transposeRestCase" } { "laws" { "law_transpose_rest" } }
     { "lean" "transposeNote (restNote 2) (3/2)" }
     { "factor" [ 2 rest-note 3/2 transpose-note ] } }
  H{ { "name" "canonLengthRest" } { "laws" { "law_canon_length" } }
     { "lean" "(canon [⟨none, 1⟩, ⟨some 1, 1⟩] 2 (3/2) 3).length" }
     { "factor" [ { { f 1 } { 1 1 } } 2 3/2 3 canon length ] } }
  H{ { "name" "canonZeroRest" } { "laws" { "law_canon_zero" } }
     { "lean" "canon [⟨none, 1⟩] 2 (3/2) 0" }
     { "shape" "list" }
     { "factor" [ { { f 1 } } 2 3/2 0 canon ] } }
} ;
