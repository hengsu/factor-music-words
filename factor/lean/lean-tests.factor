USING: factor.lean kernel sequences tools.test ;
IN: factor.lean.tests

: music-types ( -- types )
    { { "ratio" "Rat" } { "dur" "Rat" } { "factor" "Rat" }
      { "base" "Rat" } { "note" "Note" } { "phrase" "Phrase" }
      { "voices" "List Phrase" } { "freq" "Rat" }
      { "freqs" "List Rat" } } ;

! Single definitions: reverse and append need no other project words.
[ "def retro (phrase : Phrase) : Phrase := List.reverse phrase" ]
[ ": retro ( phrase -- phrase' ) reverse ;"
  { { "phrase" "Phrase" } } { "sequences" } factor>lean ]
unit-test

[ "def seq (phrase1 : Phrase) (phrase2 : Phrase) : Phrase := (phrase1 ++ phrase2)" ]
[ ": seq ( phrase phrase -- phrase' ) append ;"
  { { "phrase" "Phrase" } } { "sequences" } factor>lean ]
unit-test

! A real Factor word outside the subset is reported, not translated.
[ ": bogus ( phrase -- dur ) length ;"
  { { "phrase" "Phrase" } { "dur" "Rat" } } { "sequences" }
  factor>lean ] must-fail

! The whole music vocabulary, translated in file order so that later
! words can use the ones already translated.
[ "def note (ratio : Rat) (dur : Rat) : Note := ⟨ ratio, dur ⟩\n\ndef pitch (note : Note) : Rat := Note.pitch note\n\ndef dur (note : Note) : Rat := Note.dur note\n\ndef transposeNote (note : Note) (ratio : Rat) : Note := ⟨ (pitch note * ratio), dur note ⟩\n\ndef stretchNote (note : Note) (factor : Rat) : Note := ⟨ pitch note, (dur note * factor) ⟩\n\ndef seq (phrase1 : Phrase) (phrase2 : Phrase) : Phrase := (phrase1 ++ phrase2)\n\ndef par (phrase1 : Phrase) (phrase2 : Phrase) : List Phrase := [ phrase1, phrase2 ]\n\ndef up (phrase : Phrase) (ratio : Rat) : Phrase := List.map (fun n => transposeNote n ratio) phrase\n\ndef augment (phrase : Phrase) (factor : Rat) : Phrase := List.map (fun n => stretchNote n factor) phrase\n\ndef retro (phrase : Phrase) : Phrase := List.reverse phrase\n\ndef freqOf (note : Note) (base : Rat) : Rat := (pitch note * base)\n\ndef totalDur (phrase : Phrase) : Rat := List.foldl (fun acc n => (acc + dur n)) 0 phrase\n\ndef freqs (phrase : Phrase) (base : Rat) : List Rat := List.map (fun n => freqOf n base) phrase" ]
[ "music/music.factor" music-types factor-file>lean ]
unit-test
