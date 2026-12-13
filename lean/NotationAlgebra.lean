/-
  NotationAlgebra.lean -- interval algebra of music.notation, in Lean 4.

  This mirrors the Factor model in music/notation/model/model.factor:
  a pitch is a triple {step, semi, ratio} (C4 = {28, 0, 1}) and an
  interval is the same triple read as a difference (fifth =
  {4, 7, 3/2}).  Pitches form an affine space over the interval
  group Z x Z x Q>0; the two structures are distinct types, so
  pitch + pitch does not typecheck, exactly as in the Factor design.

  Why hand-written rather than produced by the Lean bridge
  (factor/lean)?  The bridge translates a subset of Factor words and
  explicitly excludes tuples and generic words (see
  LEAN-BRIDGE-DESIGN.md), so it cannot express the pitch/interval
  tuples or their operations.  This file therefore re-states the
  model by hand, mirroring Factor semantics componentwise, and ties
  the two together with differential checks: the #eval lines at the
  end print values that were computed independently by the Factor
  model (commands in the comment there).

  Check with:  lean lean/NotationAlgebra.lean
  (core Lean only, no Mathlib; Rat is core.)

  Ratio is Rat, not a positive-rational subtype: Factor ratios are
  arbitrary rationals in the type, musically always positive.  Laws
  that divide therefore carry a `ratio ≠ 0` hypothesis, which is
  where positivity is actually used.
-/

namespace NotationAlgebra

/-- A spelled pitch: diatonic step (C4 = 28), chromatic position
    relative to C4 = 0, exact frequency ratio relative to C4 = 1. -/
structure Pitch where
  step : Int
  semi : Int
  ratio : Rat
deriving DecidableEq, Repr

/-- An interval: the same triple read as a difference. -/
structure Interval where
  dstep : Int
  dsemi : Int
  ratio : Rat
deriving DecidableEq, Repr

/-- Transpose a pitch by an interval (componentwise add/add/mul). -/
def transpose (p : Pitch) (i : Interval) : Pitch :=
  ⟨p.step + i.dstep, p.semi + i.dsemi, p.ratio * i.ratio⟩

/-- Compose two intervals. -/
def compose (i j : Interval) : Interval :=
  ⟨i.dstep + j.dstep, i.dsemi + j.dsemi, i.ratio * j.ratio⟩

/-- The interval from `q` to `p` (Factor `pitch-interval`:
    `pitchInterval p q` transposes `q` to `p`). -/
def pitchInterval (p q : Pitch) : Interval :=
  ⟨p.step - q.step, p.semi - q.semi, p.ratio / q.ratio⟩

/-- Inverse interval (Factor `negate-interval`). -/
def negate (i : Interval) : Interval :=
  ⟨-i.dstep, -i.dsemi, i.ratio⁻¹⟩

/-- Identity interval. -/
def identity : Interval := ⟨0, 0, 1⟩

/-- Enharmonic respelling interval {1, 0, 1}: next letter, same
    chromatic position, same ratio (F# -> Gb). -/
def respellUp : Interval := ⟨1, 0, 1⟩

def respellDown : Interval := ⟨-1, 0, 1⟩

/-- Chromatic position of a diatonic step with no accidental
    (Factor `natural-semi`; C4, step 28, is 0).  Lean's Int `/` and
    `%` are floored, matching Factor's `floored-mod`. -/
def naturalSemi (step : Int) : Int :=
  (step / 7 - 4) * 12 +
    match step % 7 with
    | 0 => 0 | 1 => 2 | 2 => 4 | 3 => 5 | 4 => 7 | 5 => 9 | _ => 11

/-- Accidental of a spelled pitch, derived, not stored. -/
def alter (p : Pitch) : Int := p.semi - naturalSemi p.step

/-! ## Named intervals (name fixes step/semi; ratio names the
    just-intonation variant) -/

def octave : Interval := ⟨7, 12, 2⟩
def fifth : Interval := ⟨4, 7, 3 / 2⟩
def fourth : Interval := ⟨3, 5, 4 / 3⟩
def majorThird : Interval := ⟨2, 4, 5 / 4⟩
def minorThird : Interval := ⟨2, 3, 6 / 5⟩
/-- Whole tone, 9/8 variant (fifth-chain table). -/
def majorTone : Interval := ⟨1, 2, 9 / 8⟩
/-- Whole tone, 10/9 variant (triadic table). -/
def minorTone : Interval := ⟨1, 2, 10 / 9⟩
def syntonicComma : Interval := ⟨0, 0, 81 / 80⟩

/-- Compose an interval with itself `n` times. -/
def rep (i : Interval) : Nat → Interval
  | 0 => identity
  | n + 1 => compose (rep i n) i

/-- Twelve fifths minus seven octaves, computed, not stipulated. -/
def pythagoreanComma : Interval :=
  compose (rep fifth 12) (negate (rep octave 7))

/-! ## Group laws for intervals -/

theorem compose_assoc (i j k : Interval) :
    compose (compose i j) k = compose i (compose j k) := by
  cases i; cases j; cases k
  simp [compose, Int.add_assoc, Rat.mul_assoc]

theorem compose_comm (i j : Interval) :
    compose i j = compose j i := by
  cases i; cases j
  simp [compose, Int.add_comm, Rat.mul_comm]

theorem compose_identity (i : Interval) :
    compose i identity = i := by
  cases i
  simp [compose, identity]

theorem identity_compose (i : Interval) :
    compose identity i = i := by
  cases i
  simp [compose, identity]

theorem compose_negate (i : Interval) (h : i.ratio ≠ 0) :
    compose i (negate i) = identity := by
  cases i
  simp only [compose, negate, identity, Interval.mk.injEq,
    Rat.mul_inv_cancel _ h, and_true]
  omega

theorem negate_compose (i : Interval) (h : i.ratio ≠ 0) :
    compose (negate i) i = identity := by
  cases i
  simp only [compose, negate, identity, Interval.mk.injEq,
    Rat.inv_mul_cancel _ h, and_true]
  omega

/-! ## Affine-space laws for pitches -/

theorem transpose_compose (p : Pitch) (i j : Interval) :
    transpose p (compose i j) = transpose (transpose p i) j := by
  cases p; cases i; cases j
  simp [transpose, compose, Int.add_assoc, Rat.mul_assoc]

theorem transpose_identity (p : Pitch) :
    transpose p identity = p := by
  cases p
  simp [transpose, identity]

theorem pitchInterval_transpose (p : Pitch) (i : Interval)
    (h : p.ratio ≠ 0) :
    pitchInterval (transpose p i) p = i := by
  cases p; cases i
  simp only [transpose, pitchInterval, Interval.mk.injEq]
  refine ⟨by omega, by omega, ?_⟩
  grind

theorem transpose_pitchInterval (p q : Pitch) (h : p.ratio ≠ 0) :
    transpose p (pitchInterval q p) = q := by
  cases p; cases q
  simp only [transpose, pitchInterval, Pitch.mk.injEq]
  refine ⟨by omega, by omega, ?_⟩
  grind

/-! ## Musical identities -/

theorem fifth_add_fourth : compose fifth fourth = octave := by
  simp [compose, fifth, fourth, octave]
  grind

theorem majorThird_add_minorThird :
    compose majorThird minorThird = fifth := by
  simp [compose, majorThird, minorThird, fifth]
  grind

theorem pythagorean_comma_value :
    pythagoreanComma = ⟨-1, 0, 531441 / 524288⟩ := by
  simp [pythagoreanComma, rep, compose, negate, identity, fifth, octave]
  grind

theorem respell_preserves_ratio (p : Pitch) :
    (transpose p respellUp).ratio = p.ratio := by
  simp [transpose, respellUp]

theorem respell_preserves_semi (p : Pitch) :
    (transpose p respellUp).semi = p.semi := by
  simp [transpose, respellUp]

/-- Table F# (45/32) and table Gb (64/45) are different pitches in
    just intonation: Gb lies 2048/2025 above F#. -/
theorem enharmonic_gap :
    pitchInterval ⟨32, 6, 64 / 45⟩ ⟨31, 6, 45 / 32⟩
      = ⟨1, 0, 2048 / 2025⟩ := by
  simp [pitchInterval]
  grind

/-- Four fifths minus two octaves minus a just major third is
    the syntonic comma: the Pythagorean ditone exceeds 5/4 by
    81/80. -/
theorem syntonic_comma_value :
    compose (compose (rep fifth 4) (negate (rep octave 2)))
        (negate majorThird)
      = syntonicComma := by
  simp [rep, compose, negate, identity, fifth, octave, majorThird,
    syntonicComma]
  grind

/-! ## Differential checks against the Factor model

Concrete pitches use the default context (C tonic, triadic table):
B4 = 15/8, F4 = 4/3.  Factor side, run from the repo root:

  factor -roots=$PWD /tmp/diff.factor

with words b4/f4/fis4/ges4 from music.notation.pitches and
transpose/fifth-interval/etc. qualified from music.notation.model.
Factor printed:
  B4 + fifth  = T{ pitch {step 38} {semi 18} {ratio 2+13/16} },
                alter 1          (F#5, ratio 45/16)
  F4 + fourth = T{ pitch {step 34} {semi 10} {ratio 1+7/9} }
                                   (Bb4, ratio 16/9)
  pitch-interval F#(45/32) Gb(64/45)
              = T{ interval {dstep -1} {dsemi 0} {ratio 2025/2048} }
  fifth+fourth = {7, 12, 2};  thirds = {4, 7, 3/2}
  12 fifths - 7 octaves
              = T{ interval {dstep -1} {dsemi 0}
                            {ratio 1+7153/524288} }  (= 531441/524288)
The #eval lines below must print the same values. -/

def c4 : Pitch := ⟨28, 0, 1⟩
def b4 : Pitch := ⟨34, 11, 15 / 8⟩
def f4 : Pitch := ⟨31, 5, 4 / 3⟩

#eval transpose b4 fifth        -- expect {38, 18, 45/16}  (F#5)
#eval alter (transpose b4 fifth) -- expect 1
#eval transpose f4 fourth       -- expect {34, 10, 16/9}   (Bb4)
#eval alter (transpose f4 fourth) -- expect -1
#eval pitchInterval ⟨31, 6, 45 / 32⟩ ⟨32, 6, 64 / 45⟩
                                -- expect {-1, 0, 2025/2048}
#eval compose fifth fourth      -- expect {7, 12, 2}
#eval compose majorThird minorThird -- expect {4, 7, 3/2}
#eval pythagoreanComma          -- expect {-1, 0, 531441/524288}
#eval transpose c4 respellUp    -- expect {29, 0, 1}       (Db4 spelling, C ratio)

end NotationAlgebra

/-! ## Axiom audit: no sorryAx anywhere. -/

#print axioms NotationAlgebra.compose_assoc
#print axioms NotationAlgebra.compose_comm
#print axioms NotationAlgebra.compose_identity
#print axioms NotationAlgebra.identity_compose
#print axioms NotationAlgebra.compose_negate
#print axioms NotationAlgebra.negate_compose
#print axioms NotationAlgebra.transpose_compose
#print axioms NotationAlgebra.transpose_identity
#print axioms NotationAlgebra.pitchInterval_transpose
#print axioms NotationAlgebra.transpose_pitchInterval
#print axioms NotationAlgebra.fifth_add_fourth
#print axioms NotationAlgebra.majorThird_add_minorThird
#print axioms NotationAlgebra.pythagorean_comma_value
#print axioms NotationAlgebra.respell_preserves_ratio
#print axioms NotationAlgebra.respell_preserves_semi
#print axioms NotationAlgebra.enharmonic_gap
#print axioms NotationAlgebra.syntonic_comma_value
