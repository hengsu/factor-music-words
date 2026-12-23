! Factor Music Words -- formatters for fixed musical forms.
!
! A formatter is a higher-order combinator: give it thematic material
! and it assembles a complete piece in a classical fixed form. The
! patterns implemented here are the standard textbook schemes:
!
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
! chapter 7). The formatters that touch rests -- rest-note,
! rest-note?, delay-by and canon -- live in music.forms.rest,
! which carries its own declarations and verifies there now
! that the Note model has pitch : Option Rat (ISSUES 15);
! merging the two vocabularies again is possible but not done.
USING: arrays combinators factor.lean.decl kernel locals math
    math.functions music sequences ;
IN: music.forms

LEAN-TYPES: { { "n" "Nat" } { "k" "Nat" } { "ratio^k" "Rat" }
              { "refrain" "Phrase" } { "episodes" "List Phrase" }
              { "a" "Phrase" } { "b" "Phrase" } { "theme" "Phrase" }
              { "quots" "List (Phrase → Phrase)" }
              { "bass" "Phrase" } { "melody" "Phrase" }
              { "step" "Rat" } } ;

! --- repetition ---
:: rep ( phrase n -- phrase' )
    n [ phrase ] replicate concat ;

<PRIVATE
: (ratio^) ( ratio k -- ratio^k )
    swap <array> 1 [ * ] reduce ;
PRIVATE>

! --- the formatters ---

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
} ;
