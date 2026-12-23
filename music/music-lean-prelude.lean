/- Lean prelude for the music vocabulary (Stage 6 declarations in
   music/music.factor): the Note/Phrase model the generated
   definitions refer to.  A rest's pitch is `f` in Factor and
   `none` here (ISSUES 15), so pitch is Option Rat; the
   Inhabited default keeps the old ⟨1, 1⟩ tonic note. -/
structure Note where
  pitch : Option Rat
  dur : Rat
deriving DecidableEq, BEq, Repr

instance : Inhabited Note := ⟨⟨some 1, 1⟩⟩

abbrev Phrase := List Note
