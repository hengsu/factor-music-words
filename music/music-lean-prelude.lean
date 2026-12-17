/- Lean prelude for the music vocabulary (Stage 6 declarations in
   music/music.factor): the Note/Phrase model the generated
   definitions refer to. -/
structure Note where
  pitch : Rat
  dur : Rat
deriving DecidableEq, BEq, Repr

instance : Inhabited Note := ⟨⟨1, 1⟩⟩

abbrev Phrase := List Note
