/-
  TuningTable.lean -- tuning tables as a section of the spelling
  lattice, in Lean 4.  Companion to NotationAlgebra.lean (Stage 3
  of the music.notation Lean formalization).

  This mirrors the Factor model in
  music/notation/tuning/tuning.factor: a tuning table maps a scale
  degree {dstep mod 7, dsemi mod 12} relative to the tonic to a
  ratio within the octave.  The two tables differ only in where
  the syntonic comma 81/80 is placed: triadic puts degree 2 (D in
  C) at 10/9 and degree 6 (A) at 5/3, fifth-chain puts them at
  9/8 and 27/16; both keep D-A a perfect fifth.

  Factor builds each table from the natural-degree ratios times
  the chromatic semitone 25/24 per unit of alter (-2..2), placed
  into the octave band named by dsemi mod 12, with overrides where
  the harmonic choice differs (Db 16/15, F# 45/32, Gb 64/45,
  Ab 8/5, and triadic Bb 7/4).  The definitions below follow that
  construction; Factor's cents-rounding octave placement is
  replaced by the equivalent explicit shift (natural semi + alter
  crossing 12 or below 0), which agrees on all 35 entries of each
  table (checked against Factor output; see the differential
  #eval section).  Degrees outside alter -2..2 are `none`, where
  Factor's `spelled` throws "degree not in tuning table".

  Mathematically the table is a section (lift) of the projection
  from the interval group Z x Z x Q>0 to the spelling lattice
  Z x Z: `sectionInterval` chooses a ratio for each spelling.
  The kernel of that projection contains the syntonic comma
  {0, 0, 81/80}, and the section is NOT a group homomorphism:
  two spelled fifths compose to 9/4, but the table spells the
  resulting degree (8, 14) at 20/9 -- one comma apart.  Both
  facts are proved below, with the concrete counterexample.

  Check with (NotationAlgebra must be compiled first, so that
  `import NotationAlgebra` resolves; ./run-tests.sh does this):
    lean -o /tmp/lean-olean/NotationAlgebra.olean \
      lean/NotationAlgebra.lean
    LEAN_PATH=/tmp/lean-olean lean lean/TuningTable.lean
  (core Lean only, no Mathlib; Rat is core.)
-/

import NotationAlgebra

open NotationAlgebra

namespace TuningTable

/-- The two comma placements. -/
inductive Tuning
  | triadic
  | fifthChain
  | septimal
deriving DecidableEq, Repr

/-- A scale degree relative to the tonic.  `tableRatio` reads it
    modulo (7, 12), as Factor's table keys do. -/
structure Degree where
  dstep : Int
  dsemi : Int
deriving DecidableEq, Repr

/-- Chromatic position of a natural degree (C D E F G A B). -/
def naturalSemiDeg (d : Int) : Int :=
  match d % 7 with
  | 0 => 0 | 1 => 2 | 2 => 4 | 3 => 5 | 4 => 7 | 5 => 9 | _ => 11

/-- Natural-degree ratios; the variants differ at degrees 1 and 5
    (D and A in C), by exactly the syntonic comma. -/
def naturalRatio (t : Tuning) (d : Int) : Rat :=
  match t, d % 7 with
  | .triadic, 1 => 10 / 9
  | .septimal, 1 => 10 / 9
  | .fifthChain, 1 => 9 / 8
  | _, 0 => 1
  | _, 2 => 5 / 4
  | _, 3 => 4 / 3
  | _, 4 => 3 / 2
  | .triadic, 5 => 5 / 3
  | .septimal, 5 => 5 / 3
  | .fifthChain, 5 => 27 / 16
  | _, 6 => 15 / 8
  | _, _ => 1

/-- The alter (-2..2) of a degree, if the table covers it:
    the representative of dsemi - naturalSemiDeg (mod 12)
    in -2..2.  `none` is Factor's thrown error. -/
def alterOf (deg : Degree) : Option Int :=
  match (deg.dsemi - naturalSemiDeg deg.dstep) % 12 with
  | 0 => some 0 | 1 => some 1 | 2 => some 2
  | 10 => some (-2) | 11 => some (-1) | _ => none

/-- Chromatic semitone 25/24 per unit of alter. -/
def chromaticFactor (a : Int) : Rat :=
  if a = -2 then 576 / 625
  else if a = -1 then 24 / 25
  else if a = 1 then 25 / 24
  else if a = 2 then 625 / 576
  else 1

/-- Entries where the harmonic choice is not natural x 25/24:
    Db the minor second 16/15, F# the leading tone 45/32, Gb its
    comma-apart enharmonic 64/45, Ab the minor sixth 8/5; triadic
    Bb is the harmonic seventh 7/4 (fifth-chain keeps 9/5). -/
def overrideRatio (t : Tuning) (d s : Int) : Option Rat :=
  if t = .septimal ∧ d = 2 ∧ s = 3 then some (7 / 6)
  else if t = .septimal ∧ d = 3 ∧ s = 6 then some (7 / 5)
  else if t = .septimal ∧ d = 4 ∧ s = 6 then some (10 / 7)
  else if t = .septimal ∧ d = 6 ∧ s = 10 then some (7 / 4)
  else if d = 1 ∧ s = 1 then some (16 / 15)
  else if d = 3 ∧ s = 6 then some (45 / 32)
  else if d = 4 ∧ s = 6 then some (64 / 45)
  else if d = 5 ∧ s = 8 then some (8 / 5)
  else if t = .triadic ∧ d = 6 ∧ s = 10 then some (7 / 4)
  else none

/-- Table ratio of a degree, within the octave, relative to the
    tonic.  The final factor is Factor's octave placement: B#
    (natural semi 11, alter +1) lands at 125/128 in the table and
    `spelled` multiplies by 2; Cb lands at 48/25 with 2^-1. -/
def tableRatio (t : Tuning) (deg : Degree) : Option Rat :=
  match overrideRatio t (deg.dstep % 7) (deg.dsemi % 12) with
  | some r => some r
  | none => (alterOf deg).map fun a =>
      naturalRatio t deg.dstep * chromaticFactor a *
        (if naturalSemiDeg deg.dstep + a ≥ 12 then 1 / 2
         else if naturalSemiDeg deg.dstep + a < 0 then 2
         else 1)

/-- Natural-number power of a rational (core Lean has no
    `pow_succ` for Rat, so the recursion is spelled out). -/
def powRat (a : Rat) : Nat → Rat
  | 0 => 1
  | n + 1 => powRat a n * a

/-- 2^k for an integer octave exponent. -/
def pow2 (k : Int) : Rat :=
  if 0 ≤ k then powRat 2 k.toNat else powRat (1 / 2) (-k).toNat

theorem pow2_succ (k : Int) : pow2 (k + 1) = pow2 k * 2 := by
  by_cases h : 0 ≤ k
  · have h1 : (k + 1).toNat = k.toNat + 1 := by omega
    simp [pow2, h, show 0 ≤ k + 1 by omega, h1, powRat]
  · by_cases h1 : k = -1
    · subst h1; simp [pow2, powRat]; grind
    · have h2 : ¬ 0 ≤ k + 1 := by omega
      have h3 : (-(k + 1)).toNat + 1 = (-k).toNat := by omega
      have e1 : pow2 k = powRat (1 / 2) (-k).toNat := by simp [pow2, h]
      have e2 : pow2 (k + 1) = powRat (1 / 2) (-(k + 1)).toNat := by
        simp [pow2, h2]
      rw [e1, e2, ← h3]
      show powRat (1 / 2) (-(k + 1)).toNat
          = powRat (1 / 2) ((-(k + 1)).toNat + 1) * 2
      simp [powRat]; grind

/-- Which octave a dsemi sits in: Factor's
    `(dsemi - dsemi mod 12) / 12`. -/
def octaveExp (dsemi : Int) : Int := (dsemi - dsemi % 12) / 12

/-- Ratio of a spelling under a tonic/tuning context
    (Factor `(table-ratio)` times the tonic's own ratio). -/
def spelledRatio (t : Tuning) (tonic : Pitch) (step semi : Int) :
    Option Rat :=
  (tableRatio t ⟨step - tonic.step, semi - tonic.semi⟩).map fun r =>
    tonic.ratio * r * pow2 (octaveExp (semi - tonic.semi))

/-- Factor `spelled`: build a pitch from spelling coordinates,
    resolving the ratio in the tonic/tuning context. -/
def spelled (t : Tuning) (tonic : Pitch) (step semi : Int) :
    Option Pitch :=
  (spelledRatio t tonic step semi).map fun r => ⟨step, semi, r⟩

/-- The section itself: lift a spelling-lattice point (relative
    degree, unreduced) to the interval group by choosing the
    table ratio. -/
def sectionInterval (t : Tuning) (dstep dsemi : Int) :
    Option Interval :=
  (tableRatio t ⟨dstep, dsemi⟩).map fun r =>
    ⟨dstep, dsemi, r * pow2 (octaveExp dsemi)⟩

/-- Projection from the interval group to the spelling lattice. -/
def spellingOfInterval (i : Interval) : Int × Int := (i.dstep, i.dsemi)

/-- Factor `sharp`/`flat`: not constant-interval transpositions;
    the factor comes from the table (C->C# is 25/24, F->F# is
    135/128), and any deviation from the table is preserved. -/
def alterBy (t : Tuning) (tonic p : Pitch) (dsemi : Int) :
    Option Pitch :=
  match spelledRatio t tonic p.step (p.semi + dsemi),
      spelledRatio t tonic p.step p.semi with
  | some newR, some oldR =>
      some ⟨p.step, p.semi + dsemi, p.ratio * (newR / oldR)⟩
  | _, _ => none

def sharp (t : Tuning) (tonic p : Pitch) : Option Pitch :=
  alterBy t tonic p 1

def flat (t : Tuning) (tonic p : Pitch) : Option Pitch :=
  alterBy t tonic p (-1)

/-- Factor `comma-up`/`comma-down`: ratio only, not spelling. -/
def commaUp (p : Pitch) : Pitch := transpose p syntonicComma

def commaDown (p : Pitch) : Pitch := transpose p ⟨0, 0, 80 / 81⟩

/-! ## The scale degrees, per variant -/

theorem triadic_scale_degrees :
    [(28, 0), (29, 2), (30, 4), (31, 5), (32, 7), (33, 9),
     (34, 11)].map (fun s => spelled .triadic c4 s.1 s.2)
      = [some ⟨28, 0, 1⟩, some ⟨29, 2, 10 / 9⟩, some ⟨30, 4, 5 / 4⟩,
         some ⟨31, 5, 4 / 3⟩, some ⟨32, 7, 3 / 2⟩, some ⟨33, 9, 5 / 3⟩,
         some ⟨34, 11, 15 / 8⟩] := by
  try simp [spelled, spelledRatio, tableRatio, overrideRatio, alterOf,
    naturalRatio, naturalSemiDeg, chromaticFactor, octaveExp, pow2,
    powRat, c4]
  try grind

theorem fifthChain_scale_degrees :
    [(28, 0), (29, 2), (30, 4), (31, 5), (32, 7), (33, 9),
     (34, 11)].map (fun s => spelled .fifthChain c4 s.1 s.2)
      = [some ⟨28, 0, 1⟩, some ⟨29, 2, 9 / 8⟩, some ⟨30, 4, 5 / 4⟩,
         some ⟨31, 5, 4 / 3⟩, some ⟨32, 7, 3 / 2⟩,
         some ⟨33, 9, 27 / 16⟩, some ⟨34, 11, 15 / 8⟩] := by
  try simp [spelled, spelledRatio, tableRatio, overrideRatio, alterOf,
    naturalRatio, naturalSemiDeg, chromaticFactor, octaveExp, pow2,
    powRat, c4]
  try grind

/-- Bb: harmonic seventh 7/4 in triadic, 9/5 in fifth-chain --
    the variants differ here too, again by the comma. -/
theorem bb_seventh :
    spelled .triadic c4 34 10 = some ⟨34, 10, 7 / 4⟩ ∧
    spelled .fifthChain c4 34 10 = some ⟨34, 10, 9 / 5⟩ := by
  constructor <;>
    · try simp [spelled, spelledRatio, tableRatio, overrideRatio, alterOf,
        naturalRatio, naturalSemiDeg, chromaticFactor, octaveExp,
        pow2, powRat, c4]
      try grind

/-- Septimal: triadic naturals with 7-limit altered degrees.
    The tonic dominant seventh is 1, 5/4, 3/2, 7/4 (4:5:6:7)
    and the tonic minor triad is the subminor 1, 7/6, 3/2.
    Meantone is not formalized here: its table is powers of a
    rational fifth approximation, so its content is a cents
    error bound, not exact ratio identities. -/
theorem septimal_seventh :
    spelled .septimal c4 30 4 = some ⟨30, 4, 5 / 4⟩ ∧
    spelled .septimal c4 32 7 = some ⟨32, 7, 3 / 2⟩ ∧
    spelled .septimal c4 34 10 = some ⟨34, 10, 7 / 4⟩ ∧
    spelled .septimal c4 30 3 = some ⟨30, 3, 7 / 6⟩ ∧
    spelled .septimal c4 31 6 = some ⟨31, 6, 7 / 5⟩ := by
  refine ⟨?_, ?_, ?_, ?_, ?_⟩ <;>
    · try simp [spelled, spelledRatio, tableRatio, overrideRatio,
        alterOf, naturalRatio, naturalSemiDeg, chromaticFactor,
        octaveExp, pow2, powRat, c4]
      try grind

/-- Both placements keep D-A a perfect fifth. -/
theorem da_fifth_both :
    (spelled .triadic c4 33 9).bind (fun a =>
      (spelled .triadic c4 29 2).map (pitchInterval a)) = some fifth ∧
    (spelled .fifthChain c4 33 9).bind (fun a =>
      (spelled .fifthChain c4 29 2).map (pitchInterval a))
      = some fifth := by
  constructor <;>
    · try simp [spelled, spelledRatio, tableRatio, overrideRatio, alterOf,
        naturalRatio, naturalSemiDeg, chromaticFactor, octaveExp,
        pow2, powRat, c4, pitchInterval, fifth]
      try grind

/-- Degrees the table does not cover (alter outside -2..2) are
    `none`, where Factor throws.  C triple-sharp degree: -/
theorem uncovered_degree :
    tableRatio .triadic ⟨0, 3⟩ = none ∧
    spelled .triadic c4 28 3 = none := by
  constructor
  · simp [tableRatio, overrideRatio, alterOf, naturalSemiDeg]
  · simp [spelled, spelledRatio, tableRatio, overrideRatio, alterOf,
      naturalSemiDeg, c4]

/-! ## Section properties and octave consistency -/

/-- The table is periodic in the degree: +7 steps / +12 semis
    is the same entry. -/
theorem tableRatio_octave_periodic (t : Tuning) (d s : Int) :
    tableRatio t ⟨d + 7, s + 12⟩ = tableRatio t ⟨d, s⟩ := by
  have h1 : (d + 7) % 7 = d % 7 := by omega
  have h2 : (s + 12) % 12 = s % 12 := by omega
  have hnat : naturalSemiDeg (d + 7) = naturalSemiDeg d := by
    simp [naturalSemiDeg, h1]
  have hratio : naturalRatio t (d + 7) = naturalRatio t d := by
    cases t <;> simp [naturalRatio, h1]
  have halter : alterOf ⟨d + 7, s + 12⟩ = alterOf ⟨d, s⟩ := by
    have hmod : (s + 12 - naturalSemiDeg d) % 12
        = (s - naturalSemiDeg d) % 12 := by omega
    simp [alterOf, hnat, hmod]
  simp [tableRatio, h1, h2, hnat, hratio, halter]

/-- Octave consistency: spelling one octave up resolves to the
    same pitch transposed by the octave interval (ratio x 2),
    under any tonic and either table, whenever either side is
    defined (both are, or neither). -/
theorem spelled_octave (t : Tuning) (tonic : Pitch)
    (step semi : Int) :
    spelled t tonic (step + 7) (semi + 12)
      = (spelled t tonic step semi).map (fun p => transpose p octave) := by
  have htab : tableRatio t ⟨step + 7 - tonic.step, semi + 12 - tonic.semi⟩
      = tableRatio t ⟨step - tonic.step, semi - tonic.semi⟩ := by
    have e1 : step + 7 - tonic.step = (step - tonic.step) + 7 := by omega
    have e2 : semi + 12 - tonic.semi = (semi - tonic.semi) + 12 := by omega
    rw [e1, e2]
    exact tableRatio_octave_periodic t _ _
  have hexp : octaveExp (semi + 12 - tonic.semi)
      = octaveExp (semi - tonic.semi) + 1 := by
    simp [octaveExp]
    omega
  simp [spelled, spelledRatio, htab, hexp, pow2_succ, transpose, octave]
  cases tableRatio t ⟨step - tonic.step, semi - tonic.semi⟩ with
  | none => simp
  | some r => simp; grind

/-- `spelled` is a section of the spelling projection: a resolved
    pitch has exactly the spelling it was asked for. -/
theorem spelled_spelling (t : Tuning) (tonic : Pitch)
    (step semi : Int) (p : Pitch)
    (h : spelled t tonic step semi = some p) :
    p.step = step ∧ p.semi = semi := by
  simp [spelled, spelledRatio] at h
  cases htab : tableRatio t ⟨step - tonic.step, semi - tonic.semi⟩ with
  | none => simp [htab] at h
  | some r =>
      simp [htab] at h
      rw [← h]
      exact ⟨rfl, rfl⟩

/-- Likewise `sectionInterval` lifts the spelling lattice into
    the interval group: projecting back is the identity on every
    defined degree. -/
theorem sectionInterval_spelling (t : Tuning) (dstep dsemi : Int)
    (i : Interval) (h : sectionInterval t dstep dsemi = some i) :
    spellingOfInterval i = (dstep, dsemi) := by
  simp [sectionInterval] at h
  cases htab : tableRatio t ⟨dstep, dsemi⟩ with
  | none => simp [htab] at h
  | some r =>
      simp [htab] at h
      rw [← h]
      rfl

/-! ## The syntonic comma is in the kernel -/

/-- The comma {0, 0, 81/80} projects to the same spelling as the
    identity, but is not the identity: it lies in the kernel of
    the spelling projection. -/
theorem comma_in_kernel :
    spellingOfInterval syntonicComma = spellingOfInterval identity ∧
    syntonicComma ≠ identity := by
  constructor
  · simp [spellingOfInterval, syntonicComma, identity]
  · simp [syntonicComma, identity, Interval.mk.injEq]
    grind

/-- Comma adjustment maps every spelling to itself, scaling only
    the ratio. -/
theorem comma_maps_spelling_to_itself (p : Pitch) :
    (commaUp p).step = p.step ∧ (commaUp p).semi = p.semi ∧
    (commaUp p).ratio = p.ratio * (81 / 80) ∧
    (commaDown p).step = p.step ∧ (commaDown p).semi = p.semi ∧
    (commaDown p).ratio = p.ratio * (80 / 81) := by
  simp [commaUp, commaDown, transpose, syntonicComma]

/-- The same spelling D is 10/9 in triadic and 9/8 in
    fifth-chain; the interval between the two resolutions is
    exactly the syntonic comma, and comma-up carries the triadic
    resolution to the fifth-chain one.  Same for A (5/3 -> 27/16). -/
theorem comma_placement_d_a :
    spelled .triadic c4 29 2 = some ⟨29, 2, 10 / 9⟩ ∧
    spelled .fifthChain c4 29 2 = some ⟨29, 2, 9 / 8⟩ ∧
    pitchInterval ⟨29, 2, 9 / 8⟩ ⟨29, 2, 10 / 9⟩ = syntonicComma ∧
    (spelled .triadic c4 29 2).map commaUp
      = spelled .fifthChain c4 29 2 ∧
    (spelled .triadic c4 33 9).map commaUp
      = spelled .fifthChain c4 33 9 := by
  refine ⟨?_, ?_, ?_, ?_, ?_⟩ <;>
    · try simp [spelled, spelledRatio, tableRatio, overrideRatio, alterOf,
        naturalRatio, naturalSemiDeg, chromaticFactor, octaveExp,
        pow2, powRat, c4, pitchInterval, syntonicComma, commaUp,
        transpose]
      try grind

/-! ## The section is not a homomorphism -/

/-- Concrete counterexample.  The spelled fifth degree (4, 7)
    lifts to the fifth interval {4, 7, 3/2}; composing it with
    itself gives {8, 14, 9/4}.  But the table spells the summed
    degree (8, 14) -- D above the octave -- at 20/9.  The
    spelling components agree; the ratios differ by the syntonic
    comma (9/4) / (20/9) = 81/80. -/
theorem fifth_composition_counterexample :
    sectionInterval .triadic 4 7 = some fifth ∧
    compose fifth fifth = ⟨8, 14, 9 / 4⟩ ∧
    sectionInterval .triadic 8 14 = some ⟨8, 14, 20 / 9⟩ ∧
    (⟨8, 14, 9 / 4⟩ : Interval) ≠ ⟨8, 14, 20 / 9⟩ := by
  refine ⟨?_, ?_, ?_, ?_⟩ <;>
    · try simp [sectionInterval, tableRatio, overrideRatio, alterOf,
        naturalRatio, naturalSemiDeg, chromaticFactor, octaveExp,
        pow2, powRat, fifth, compose, Interval.mk.injEq]
      try grind

/-- Hence no tuning section of this form is a group
    homomorphism from the spelling lattice (addition) to the
    interval group (composition): the triadic section already
    fails at (4, 7) + (4, 7). -/
theorem section_not_homomorphism :
    ¬ ∀ x y : Int × Int,
      sectionInterval .triadic (x.1 + y.1) (x.2 + y.2)
        = (sectionInterval .triadic x.1 x.2).bind fun i =>
            (sectionInterval .triadic y.1 y.2).map (compose i) := by
  intro h
  have h47 := h (4, 7) (4, 7)
  simp [sectionInterval, tableRatio, overrideRatio, alterOf,
    naturalRatio, naturalSemiDeg, chromaticFactor, octaveExp, pow2,
    powRat, compose, Interval.mk.injEq] at h47
  grind

/-- The same failure one degree lower: two triadic whole tones
    (10/9)^2 = 100/81 do not make the table's major third 5/4. -/
theorem tone_composition_counterexample :
    sectionInterval .triadic 1 2 = some minorTone ∧
    compose minorTone minorTone = ⟨2, 4, 100 / 81⟩ ∧
    sectionInterval .triadic 2 4 = some majorThird ∧
    (⟨2, 4, 100 / 81⟩ : Interval) ≠ majorThird := by
  refine ⟨?_, ?_, ?_, ?_⟩ <;>
    · try simp [sectionInterval, tableRatio, overrideRatio, alterOf,
        naturalRatio, naturalSemiDeg, chromaticFactor, octaveExp,
        pow2, powRat, minorTone, majorThird, compose,
        Interval.mk.injEq]
      try grind

/-! ## Enharmonic distinction is preserved -/

/-- In C triadic, F# and Gb share a chromatic position but are
    different pitches: 45/32 against 64/45, Gb lying 2048/2025
    above F#.  The table does not identify enharmonics. -/
theorem enharmonic_fsharp_gflat :
    spelled .triadic c4 31 6 = some ⟨31, 6, 45 / 32⟩ ∧
    spelled .triadic c4 32 6 = some ⟨32, 6, 64 / 45⟩ ∧
    (45 / 32 : Rat) ≠ 64 / 45 ∧
    pitchInterval ⟨32, 6, 64 / 45⟩ ⟨31, 6, 45 / 32⟩
      = ⟨1, 0, 2048 / 2025⟩ := by
  refine ⟨?_, ?_, ?_, ?_⟩
  · simp [spelled, spelledRatio, tableRatio, overrideRatio, octaveExp,
      pow2, powRat, c4]
  · simp [spelled, spelledRatio, tableRatio, overrideRatio, octaveExp,
      pow2, powRat, c4]
  · grind
  · simp [pitchInterval]
    grind

/-! ## Sharp/flat preserve deviation; tonic context -/

/-- Deviation from the table is preserved by `sharp`: the
    sharpened pitch stands in the same ratio to the table's
    sharpened spelling as the original did to its own. -/
theorem sharp_preserves_deviation (t : Tuning) (tonic p q : Pitch)
    (newR oldR : Rat)
    (hnew : spelledRatio t tonic p.step (p.semi + 1) = some newR)
    (hold : spelledRatio t tonic p.step p.semi = some oldR)
    (hnew0 : newR ≠ 0)
    (h : sharp t tonic p = some q) :
    q.ratio / newR = p.ratio / oldR := by
  simp [sharp, alterBy, hnew, hold] at h
  rw [← h]
  grind

/-- Concrete sharp factors: C->C# is 25/24, F->F# lands on the
    table F# 45/32 (a factor of 135/128 over F 4/3), and
    sharpening a comma-up C keeps the comma: 135/128. -/
theorem sharp_concrete :
    sharp .triadic c4 c4 = some ⟨28, 1, 25 / 24⟩ ∧
    sharp .triadic c4 ⟨31, 5, 4 / 3⟩ = some ⟨31, 6, 45 / 32⟩ ∧
    (45 / 32 : Rat) / (4 / 3) = 135 / 128 ∧
    sharp .triadic c4 (commaUp c4) = some ⟨28, 1, 135 / 128⟩ := by
  refine ⟨?_, ?_, ?_, ?_⟩ <;>
    · try simp [sharp, alterBy, spelledRatio, tableRatio, overrideRatio,
        alterOf, naturalRatio, naturalSemiDeg, chromaticFactor,
        octaveExp, pow2, powRat, c4, commaUp, transpose, syntonicComma]
      try grind

/-- The same table serves under another tonic: under G
    (⟨32, 7, 3/2⟩), C resolves to 1 and D to 9/8 in triadic --
    the comma moves with the tonic, as in NOTATION-DESIGN.md
    section 3 -- and A to 27/16 in fifth-chain. -/
theorem g_tonic_example :
    spelled .triadic ⟨32, 7, 3 / 2⟩ 28 0 = some ⟨28, 0, 1⟩ ∧
    spelled .triadic ⟨32, 7, 3 / 2⟩ 29 2 = some ⟨29, 2, 9 / 8⟩ ∧
    spelled .triadic ⟨32, 7, 3 / 2⟩ 33 9 = some ⟨33, 9, 5 / 3⟩ ∧
    spelled .fifthChain ⟨32, 7, 3 / 2⟩ 33 9 = some ⟨33, 9, 27 / 16⟩ := by
  refine ⟨?_, ?_, ?_, ?_⟩ <;>
    · try simp [spelled, spelledRatio, tableRatio, overrideRatio, alterOf,
        naturalRatio, naturalSemiDeg, chromaticFactor, octaveExp,
        pow2, powRat]
      try grind


/-! ## Moving the anchor closes the dominant seventh -/

/-- The septimal table anchors its harmonic seventh at the
    tonic.  Under the home C anchor, the dominant seventh
    G-B-D-F spells F at 8/3, a septimal comma (64/63) above
    the harmonic seventh 7/4 over G.  Re-anchoring the same
    table at G (the anchor shift of `score-retune/anchored`
    in the Factor model) spells B, D, F at 15/8, 9/4, 21/8,
    so over the anchor G = 3/2 the chord is exactly
    1 : 5/4 : 3/2 : 7/4, i.e. 4:5:6:7.  The remedy for a
    dominant seventh on the dominant degree is a moved
    anchor, not a bigger table. -/
theorem dominant_seventh_anchor :
    spelled .septimal c4 38 17 = some ⟨38, 17, 8 / 3⟩ ∧
    (8 / 3 : Rat) / (3 / 2) = 16 / 9 ∧
    (16 / 9 : Rat) / (7 / 4) = 64 / 63 ∧
    spelled .septimal ⟨32, 7, 3 / 2⟩ 34 11
      = some ⟨34, 11, 15 / 8⟩ ∧
    spelled .septimal ⟨32, 7, 3 / 2⟩ 36 14
      = some ⟨36, 14, 9 / 4⟩ ∧
    spelled .septimal ⟨32, 7, 3 / 2⟩ 38 17
      = some ⟨38, 17, 21 / 8⟩ ∧
    (15 / 8 : Rat) / (3 / 2) = 5 / 4 ∧
    (9 / 4 : Rat) / (3 / 2) = 3 / 2 ∧
    (21 / 8 : Rat) / (3 / 2) = 7 / 4 := by
  refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩ <;>
    · try simp [spelled, spelledRatio, tableRatio, overrideRatio,
        alterOf, naturalRatio, naturalSemiDeg, chromaticFactor,
        octaveExp, pow2, powRat, c4]
      try grind

/-! ## Differential checks against the Factor model

Factor side, run from the repo root:

  factor -roots=$PWD /tmp/tuning-dump.factor

with `spelled`/`sharp`/`comma-up`/`with-tonic`/`with-tuning`
from music.notation.tuning and `pitch-interval` from
music.notation.model.  Factor printed (ratios in its mixed
notation, converted here):

  C triadic spelled: C4 1, D4 10/9, E4 5/4, F4 4/3, G4 3/2,
    A4 5/3, B4 15/8, F#4 45/32, Gb4 64/45, Bb4 7/4, Db4 16/15,
    Ab4 8/5, C#4 25/24, B#4 125/64, Cb4 24/25, C5 2, D5 20/9,
    C3 1/2, B3 15/16
  C fifth-chain spelled: D4 9/8, A4 27/16, Bb4 9/5 (rest as above)
  G tonic triadic: c4 1, d4 9/8, a4 5/3, fis4 45/32
  G tonic fifth-chain: c4 1, d4 9/8, a4 27/16, fis4 45/32
  sharp c4 = 25/24; sharp (comma-up c4) = 135/128;
  F->F# factor 135/128
  D ratio squared 100/81 vs E 5/4; G ratio squared 9/4 vs
  spelled d5 20/9; A-D pitch-interval {4, 7, 3/2} both variants
  Full tables (35 entries each) also dumped and matched the
  construction above entry for entry, e.g. triadic
  {6,0} 125/128, {0,10} 1152/625, {1,0} 128/125 against
  fifth-chain {1,0} 648/625, {5,11} 1875/1024.
The #eval lines below must print the same values. -/

#eval spelled .triadic c4 28 0    -- expect some {28, 0, 1}
#eval spelled .triadic c4 29 2    -- expect some {29, 2, 10/9}
#eval spelled .triadic c4 33 9    -- expect some {33, 9, 5/3}
#eval spelled .triadic c4 31 6    -- expect some {31, 6, 45/32}  (F#)
#eval spelled .triadic c4 32 6    -- expect some {32, 6, 64/45}  (Gb)
#eval spelled .triadic c4 34 10   -- expect some {34, 10, 7/4}   (Bb)
#eval spelled .triadic c4 29 1    -- expect some {29, 1, 16/15}  (Db)
#eval spelled .triadic c4 33 8    -- expect some {33, 8, 8/5}    (Ab)
#eval spelled .triadic c4 34 12   -- expect some {34, 12, 125/64} (B#)
#eval spelled .triadic c4 28 (-1) -- expect some {28, -1, 24/25} (Cb)
#eval spelled .triadic c4 35 12   -- expect some {35, 12, 2}      (C5)
#eval spelled .triadic c4 36 14   -- expect some {36, 14, 20/9}   (D5)
#eval spelled .triadic c4 21 (-12) -- expect some {21, -12, 1/2}  (C3)
#eval spelled .triadic c4 27 (-1) -- expect some {27, -1, 15/16}  (B3)
#eval spelled .fifthChain c4 29 2 -- expect some {29, 2, 9/8}
#eval spelled .fifthChain c4 33 9 -- expect some {33, 9, 27/16}
#eval spelled .fifthChain c4 34 10 -- expect some {34, 10, 9/5}
#eval spelled .triadic ⟨32, 7, 3 / 2⟩ 29 2
                                  -- expect some {29, 2, 9/8} (G tonic)
#eval sharp .triadic c4 c4        -- expect some {28, 1, 25/24}
#eval sharp .triadic c4 (commaUp c4)
                                  -- expect some {28, 1, 135/128}
#eval sectionInterval .triadic 8 14
                                  -- expect some {8, 14, 20/9}
#eval compose fifth fifth         -- expect {8, 14, 9/4}
#eval tableRatio .triadic ⟨6, 0⟩  -- expect some 125/128 (B# degree)
#eval tableRatio .triadic ⟨0, 10⟩ -- expect some 1152/625 (Cbb degree)
#eval tableRatio .fifthChain ⟨1, 0⟩ -- expect some 648/625 (Dbb degree)
#eval tableRatio .fifthChain ⟨5, 11⟩ -- expect some 1875/1024 (A##)
#eval spelled .septimal ⟨32, 7, 3 / 2⟩ 38 17
                                  -- expect some {38, 17, 21/8} (F over G anchor)

end TuningTable

/-! ## Axiom audit: no sorryAx anywhere. -/

#print axioms TuningTable.pow2_succ
#print axioms TuningTable.triadic_scale_degrees
#print axioms TuningTable.fifthChain_scale_degrees
#print axioms TuningTable.bb_seventh
#print axioms TuningTable.septimal_seventh
#print axioms TuningTable.da_fifth_both
#print axioms TuningTable.uncovered_degree
#print axioms TuningTable.tableRatio_octave_periodic
#print axioms TuningTable.spelled_octave
#print axioms TuningTable.spelled_spelling
#print axioms TuningTable.sectionInterval_spelling
#print axioms TuningTable.comma_in_kernel
#print axioms TuningTable.comma_maps_spelling_to_itself
#print axioms TuningTable.comma_placement_d_a
#print axioms TuningTable.fifth_composition_counterexample
#print axioms TuningTable.section_not_homomorphism
#print axioms TuningTable.tone_composition_counterexample
#print axioms TuningTable.enharmonic_fsharp_gflat
#print axioms TuningTable.sharp_preserves_deviation
#print axioms TuningTable.sharp_concrete
#print axioms TuningTable.g_tonic_example
#print axioms TuningTable.dominant_seventh_anchor
