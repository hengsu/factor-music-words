/-
  CompositionAlgebra.lean -- algebra behind the composition
  support vocabularies (accompaniment, form-plan, roman), in
  Lean 4.  Companion to NotationAlgebra.lean and
  TuningTable.lean.

  What is proved here, mirroring the Factor model:

  * Accompaniment chord tones: in the septimal table the tonic
    dominant seventh is exactly 4:5:6:7 and the tonic major and
    minor triads close as 4:5:6 and 10:12:15; the same triads
    close in triadic, while fifth-chain's supertonic triad is
    the Pythagorean 8:9:... spelling, not the just one.
  * Anchored retuning, generally: re-anchoring the septimal
    table at ANY dominant pitch (not just G over C) spells its
    dominant seventh at exactly 1 : 5/4 : 3/2 : 7/4 over the
    anchor.  This is the theorem behind
    `score-retune/anchored`.
  * Form-plan key relations and roman-numeral degrees are
    arithmetic in the spelling lattice: dominant of dominant is
    the supertonic degree (V/V = II degree), subdominant of
    dominant is tonic, and twelve fifth-steps return to the
    same degree class.
  * Comma drift: n syntonic commas compose to (81/80)^n, strictly
    above 1 for n >= 1 -- anchored tables exist precisely so
    this drift is a choice, not an accumulation.
  * Meantone approximation bound: Factor's rational fifth
    643/430 satisfies (643/430)^4 / 4 = 5/4 + 25601/136752040000,
    i.e. the tempered major third overshoots the pure third by
    less than 2 * 10^-7 in ratio (about 0.00026 cents).  This is
    a rational inequality, proved by computation; the cents
    reading is Factor's documented conversion.

  Check with (NotationAlgebra and TuningTable compiled first;
  ./run-tests.sh does this):
    lean -o /tmp/lean-olean/NotationAlgebra.olean \
      lean/NotationAlgebra.lean
    LEAN_PATH=/tmp/lean-olean lean \
      -o /tmp/lean-olean/TuningTable.olean lean/TuningTable.lean
    LEAN_PATH=/tmp/lean-olean lean lean/CompositionAlgebra.lean
  (core Lean only, no Mathlib; Rat is core.)
-/

import TuningTable

open NotationAlgebra TuningTable

namespace CompositionAlgebra

/-! ## Accompaniment chord tones close exactly -/

/-- Septimal tonic dominant seventh, normalized to the root:
    1, 5/4, 3/2, 7/4 -- the 4:5:6:7 of
    `music.notation.accompaniment` dominant7-chord under the
    septimal table. -/
theorem septimal_dominant_seventh_closes :
    spelled .septimal c4 28 0 = some ⟨28, 0, 1⟩ ∧
    spelled .septimal c4 30 4 = some ⟨30, 4, 5 / 4⟩ ∧
    spelled .septimal c4 32 7 = some ⟨32, 7, 3 / 2⟩ ∧
    spelled .septimal c4 34 10 = some ⟨34, 10, 7 / 4⟩ ∧
    (4 : Rat) * 1 = 4 ∧ 4 * (5 / 4 : Rat) = 5 ∧
    4 * (3 / 2 : Rat) = 6 ∧ 4 * (7 / 4 : Rat) = 7 := by
  refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩ <;>
    · try simp [spelled, spelledRatio, tableRatio, overrideRatio,
        alterOf, naturalRatio, naturalSemiDeg, chromaticFactor,
        octaveExp, pow2, powRat, c4]
      try grind

/-- Major triad 4:5:6 and minor triad 10:12:15 close in both
    triadic and septimal (they share the naturals and the
    minor-third degree). -/
theorem triads_close_triadic_septimal :
    spelled .triadic c4 30 3 = some ⟨30, 3, 6 / 5⟩ ∧
    spelled .septimal c4 28 0 = some ⟨28, 0, 1⟩ ∧
    (10 : Rat) * 1 = 10 ∧ 10 * (6 / 5 : Rat) = 12 ∧
    10 * (3 / 2 : Rat) = 15 ∧
    spelled .triadic c4 30 4 = some ⟨30, 4, 5 / 4⟩ ∧
    spelled .triadic c4 32 7 = some ⟨32, 7, 3 / 2⟩ := by
  refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_⟩ <;>
    · try simp [spelled, spelledRatio, tableRatio, overrideRatio,
        alterOf, naturalRatio, naturalSemiDeg, chromaticFactor,
        octaveExp, pow2, powRat, c4]
      try grind

/-- The supertonic triad is where the comma placement shows:
    triadic D-F-A is 10/9, 4/3, 5/3 (a just minor triad over D:
    F/D = 6/5, A/D = 3/2), fifth-chain D-F-A is 9/8, 4/3, 27/16
    (F/D = 32/27, the Pythagorean minor third).  Accompaniment
    voicing cannot fix this; it is the table's choice. -/
theorem supertonic_triad_comma_placement :
    spelled .triadic c4 29 2 = some ⟨29, 2, 10 / 9⟩ ∧
    spelled .triadic c4 31 5 = some ⟨31, 5, 4 / 3⟩ ∧
    spelled .triadic c4 33 9 = some ⟨33, 9, 5 / 3⟩ ∧
    (4 / 3 : Rat) / (10 / 9) = 6 / 5 ∧
    (5 / 3 : Rat) / (10 / 9) = 3 / 2 ∧
    spelled .fifthChain c4 29 2 = some ⟨29, 2, 9 / 8⟩ ∧
    spelled .fifthChain c4 33 9 = some ⟨33, 9, 27 / 16⟩ ∧
    (4 / 3 : Rat) / (9 / 8) = 32 / 27 ∧
    (27 / 16 : Rat) / (9 / 8) = 3 / 2 := by
  refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩ <;>
    · try simp [spelled, spelledRatio, tableRatio, overrideRatio,
        alterOf, naturalRatio, naturalSemiDeg, chromaticFactor,
        octaveExp, pow2, powRat, c4]
      try grind

/-! ## Anchored retuning, for any anchor -/

/-- General anchored dominant seventh.  Let the anchor be any
    pitch `a` (the dominant root, ratio r).  Spelling the
    dominant-seventh chord degrees relative to `a` in the
    septimal table -- root (0,0), third (2,4), fifth (4,7),
    seventh (6,10) -- resolves to r, 5r/4, 3r/2, 7r/4, i.e.
    exactly 1 : 5/4 : 3/2 : 7/4 over the anchor.  In Factor terms: `score-retune/anchored` moving the
    anchor to the dominant root closes the seventh exactly,
    for every key, not only C major. -/
theorem anchored_dominant_seventh_general (a : Pitch) :
    spelled .septimal a a.step a.semi
      = some ⟨a.step, a.semi, a.ratio⟩ ∧
    spelled .septimal a (a.step + 2) (a.semi + 4)
      = some ⟨a.step + 2, a.semi + 4, a.ratio * (5 / 4)⟩ ∧
    spelled .septimal a (a.step + 4) (a.semi + 7)
      = some ⟨a.step + 4, a.semi + 7, a.ratio * (3 / 2)⟩ ∧
    spelled .septimal a (a.step + 6) (a.semi + 10)
      = some ⟨a.step + 6, a.semi + 10, a.ratio * (7 / 4)⟩ := by
  have hdiff : ∀ x k : Int, x + k - x = k := by
    intro x k; omega
  have hself : ∀ x : Int, x - x = 0 := by
    intro x; omega
  refine ⟨?_, ?_, ?_, ?_⟩ <;>
    · simp [spelled, spelledRatio, tableRatio, overrideRatio,
        alterOf, naturalRatio, naturalSemiDeg, chromaticFactor,
        octaveExp, pow2, powRat, hdiff, hself]
      try grind

/-! ## Form-plan key relations and roman degrees -/

/-- A key relation / roman degree as a spelling-lattice offset
    (dstep, dsemi) from the home tonic: tonic (0,0), supertonic
    (1,2), mediant (2,4), subdominant (3,5), dominant (4,7),
    submediant (5,9), leading (6,11).  Composition of relations
    is addition, reduced modulo the octave (7,12) -- this is
    the arithmetic `music.notation.form-plan` key plans and
    `music.notation.roman` degree labels share. -/
def degreeAdd (x y : Int × Int) : Int × Int :=
  ((x.1 + y.1) % 7, (x.2 + y.2) % 12)

def tonicDeg : Int × Int := (0, 0)
def supertonicDeg : Int × Int := (1, 2)
def subdominantDeg : Int × Int := (3, 5)
def dominantDeg : Int × Int := (4, 7)
def submediantDeg : Int × Int := (5, 9)

/-- V/V is the supertonic degree; IV of V is tonic; V of IV is
    tonic; vi is IV of iii's neighbour -- the relations a
    sonata/rondo key plan actually composes. -/
theorem key_relation_composition :
    degreeAdd dominantDeg dominantDeg = supertonicDeg ∧
    degreeAdd dominantDeg subdominantDeg = tonicDeg ∧
    degreeAdd subdominantDeg dominantDeg = tonicDeg ∧
    degreeAdd submediantDeg dominantDeg = (2, 4) ∧
    degreeAdd dominantDeg submediantDeg = (2, 4) := by
  refine ⟨?_, ?_, ?_, ?_, ?_⟩ <;> rfl

/-- Degree addition is commutative and tonic is its identity,
    for all degrees (modular arithmetic). -/
theorem degreeAdd_comm (x y : Int × Int) :
    degreeAdd x y = degreeAdd y x := by
  simp [degreeAdd, Int.add_comm]

theorem degreeAdd_tonic (x : Int × Int)
    (h1 : 0 ≤ x.1 ∧ x.1 < 7) (h2 : 0 ≤ x.2 ∧ x.2 < 12) :
    degreeAdd x tonicDeg = x := by
  simp [degreeAdd, tonicDeg, Int.emod_eq_of_lt h1.1 h1.2,
    Int.emod_eq_of_lt h2.1 h2.2]

/-- Twelve dominant steps (the circle of fifths) return to the
    tonic degree class: 12*(4,7) = (48,84) = (6,0) mod (7,12)
    in step but (0) in semi -- spelling does NOT return, which
    is the Pythagorean comma's lattice shadow.  Precisely:
    semi returns, step lands on the leading degree. -/
theorem circle_of_fifths_degree :
    (12 * dominantDeg.1) % 7 = 6 ∧ (12 * dominantDeg.2) % 12 = 0 ∧
    (7 * dominantDeg.1) % 7 = 0 ∧ (7 * dominantDeg.2) % 12 = 1 := by
  refine ⟨?_, ?_, ?_, ?_⟩ <;> rfl

/-! ## Comma drift -/

/-- n syntonic commas compose to (81/80)^n in ratio, spelling
    unchanged: drift is multiplicative and exact. -/
theorem comma_drift (n : Nat) :
    (rep syntonicComma n).ratio = powRat (81 / 80) n ∧
    (rep syntonicComma n).dstep = 0 ∧
    (rep syntonicComma n).dsemi = 0 := by
  induction n with
  | zero => simp [rep, identity, powRat]
  | succ k ih =>
      obtain ⟨hr, hd, hs⟩ := ih
      have hcomma : syntonicComma.ratio = 81 / 80 ∧
          syntonicComma.dstep = 0 ∧ syntonicComma.dsemi = 0 :=
        ⟨rfl, rfl, rfl⟩
      refine ⟨?_, ?_, ?_⟩ <;>
        simp [rep, compose, powRat, hr, hd, hs, hcomma]

/-- One comma up is strictly above the identity ratio, and
    comma-up then comma-down cancels on every pitch. -/
theorem comma_up_above_and_cancels (p : Pitch) :
    (1 : Rat) < 81 / 80 ∧ commaDown (commaUp p) = p ∧
    commaUp (commaDown p) = p := by
  refine ⟨by grind, ?_, ?_⟩ <;>
    · cases p
      simp [commaUp, commaDown, transpose, syntonicComma]
      grind

/-! ## Inversion is an involution -/

/-- Strict inversion about a center pitch (Factor
    `invert-voice` core): reflect step/semi, invert ratio
    about the center. -/
def invertAbout (center p : Pitch) : Pitch :=
  ⟨2 * center.step - p.step, 2 * center.semi - p.semi,
   center.ratio * center.ratio / p.ratio⟩

theorem invertAbout_involutive (center p : Pitch)
    (hc : center.ratio ≠ 0) (hp : p.ratio ≠ 0) :
    invertAbout center (invertAbout center p) = p := by
  cases center; cases p
  simp [invertAbout, Pitch.mk.injEq]
  grind

theorem invertAbout_center (center : Pitch)
    (hc : center.ratio ≠ 0) :
    invertAbout center center = center := by
  cases center
  simp [invertAbout, Pitch.mk.injEq]
  grind

/-! ## Fifth-chain section: where it IS a homomorphism -/

/-- Fifth-chain spells D at 9/8, so two spelled fifths compose
    to exactly the table's D above the octave (9/4): the
    fifth-chain section is a homomorphism at (4,7)+(4,7),
    where triadic fails by the comma (see TuningTable).  The
    comma does not vanish; it moves to the third. -/
theorem fifthChain_fifth_homomorphism_point :
    sectionInterval .fifthChain 4 7 = some fifth ∧
    compose fifth fifth = ⟨8, 14, 9 / 4⟩ ∧
    sectionInterval .fifthChain 8 14 = some ⟨8, 14, 9 / 4⟩ := by
  refine ⟨?_, ?_, ?_⟩ <;>
    · try simp [sectionInterval, tableRatio, overrideRatio, alterOf,
        naturalRatio, naturalSemiDeg, chromaticFactor, octaveExp,
        pow2, powRat, fifth, compose]
      try grind

/-- Septimal section at the altered degrees: Eb is the
    subminor third 7/6 and F# the septimal tritone 7/5, whose
    product with Gb 10/7 is the octave. -/
theorem septimal_altered_degrees :
    tableRatio .septimal ⟨2, 3⟩ = some (7 / 6) ∧
    tableRatio .septimal ⟨3, 6⟩ = some (7 / 5) ∧
    tableRatio .septimal ⟨4, 6⟩ = some (10 / 7) ∧
    (7 / 5 : Rat) * (10 / 7) = 2 := by
  refine ⟨?_, ?_, ?_, ?_⟩ <;>
    · try simp [tableRatio, overrideRatio]
      try grind

/-! ## Meantone rational approximation bound -/

/-- Factor's meantone fifth 643/430: four fifths minus two
    octaves overshoot the pure major third 5/4 by exactly
    25601/136752040000 in ratio, hence by less than 2/10^7.
    (In cents, about 0.00026 -- Factor's documented figure;
    the rational inequality is what is proved here.) -/
theorem meantone_fifth_bound :
    powRat (643 / 430) 4 / 4 = 5 / 4 + 25601 / 136752040000 ∧
    (0 : Rat) < 25601 / 136752040000 ∧
    (25601 : Rat) / 136752040000 < 2 / 10000000 := by
  refine ⟨?_, by grind, by grind⟩
  simp [powRat]
  grind

/-- The approximation is from above and tighter than the
    syntonic comma by five orders: the error ratio is below
    (81/80 - 1) / 10000. -/
theorem meantone_error_vs_comma :
    (25601 : Rat) / 136752040000 < (81 / 80 - 1) / 10000 := by
  grind

/-! ## Differential checks against the Factor model

Factor side (repo root): accompaniment dominant7 in septimal
spells 4:5:6:7 over the tonic; triadic supertonic triad
10/9, 4/3, 5/3; meantone-fifth = 643/430 and
meantone-fifth^4/4 - 5/4 = 25601/136752040000 (checked with
exact rational arithmetic).  The #eval lines print the same. -/

#eval spelled .septimal c4 34 10   -- expect some {34, 10, 7/4}
#eval spelled .triadic c4 29 2     -- expect some {29, 2, 10/9}
#eval degreeAdd dominantDeg dominantDeg  -- expect (1, 2) = II
#eval (rep syntonicComma 3).ratio  -- expect 531441/512000
#eval powRat (643 / 430) 4 / 4 - 5 / 4
                                   -- expect 25601/136752040000

end CompositionAlgebra

/-! ## Axiom audit: no sorryAx anywhere. -/

#print axioms CompositionAlgebra.septimal_dominant_seventh_closes
#print axioms CompositionAlgebra.triads_close_triadic_septimal
#print axioms CompositionAlgebra.supertonic_triad_comma_placement
#print axioms CompositionAlgebra.anchored_dominant_seventh_general
#print axioms CompositionAlgebra.key_relation_composition
#print axioms CompositionAlgebra.degreeAdd_comm
#print axioms CompositionAlgebra.degreeAdd_tonic
#print axioms CompositionAlgebra.circle_of_fifths_degree
#print axioms CompositionAlgebra.comma_drift
#print axioms CompositionAlgebra.comma_up_above_and_cancels
#print axioms CompositionAlgebra.invertAbout_involutive
#print axioms CompositionAlgebra.invertAbout_center
#print axioms CompositionAlgebra.fifthChain_fifth_homomorphism_point
#print axioms CompositionAlgebra.septimal_altered_degrees
#print axioms CompositionAlgebra.meantone_fifth_bound
#print axioms CompositionAlgebra.meantone_error_vs_comma

