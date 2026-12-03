USING: assocs factor.lean factor.lean.private kernel sequences tools.test ;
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

! ---------- Stage 2: shuffles ----------
[ "def square (x : Rat) : Rat := (x * x)" ]
[ ": square ( x -- y ) dup * ;"
  { { "x" "Rat" } { "y" "Rat" } } { "kernel" "math" } factor>lean ]
unit-test

[ "def swapSub (a : Rat) (b : Rat) : Rat := (b - a)" ]
[ ": swap-sub ( a b -- y ) swap - ;"
  { { "a" "Rat" } { "b" "Rat" } { "y" "Rat" } }
  { "kernel" "math" } factor>lean ]
unit-test

[ "def overTest (a : Rat) (b : Rat) : Rat := (a + (b * a))" ]
[ ": over-test ( a b -- y ) over * + ;"
  { { "a" "Rat" } { "b" "Rat" } { "y" "Rat" } }
  { "kernel" "math" } factor>lean ]
unit-test

[ "def rotTest (a : Rat) (b : Rat) (c : Rat) : Rat := (b + (c + a))" ]
[ ": rot-test ( a b c -- y ) rot + + ;"
  { { "a" "Rat" } { "b" "Rat" } { "c" "Rat" } { "y" "Rat" } }
  { "kernel" "math" } factor>lean ]
unit-test

[ "def nipTest (a : Rat) (b : Rat) (c : Rat) : Rat := (a + c)" ]
[ ": nip-test ( a b c -- y ) nip + ;"
  { { "a" "Rat" } { "b" "Rat" } { "c" "Rat" } { "y" "Rat" } }
  { "kernel" "math" } factor>lean ]
unit-test

[ "def tuckTest (a : Rat) (b : Rat) : Rat := (b * (a + b))" ]
[ ": tuck-test ( a b -- y ) tuck + * ;"
  { { "a" "Rat" } { "b" "Rat" } { "y" "Rat" } }
  { "kernel" "math" } factor>lean ]
unit-test

[ "def pickTest (a : Rat) (b : Rat) (c : Rat) : Rat := (a + (b + (c + a)))" ]
[ ": pick-test ( a b c -- y ) pick + + + ;"
  { { "a" "Rat" } { "b" "Rat" } { "c" "Rat" } { "y" "Rat" } }
  { "kernel" "math" } factor>lean ]
unit-test

[ "def dup2Test (a : Rat) (b : Rat) : Rat := (a * (b * (a * b)))" ]
[ ": dup2-test ( a b -- y ) 2dup * * * ;"
  { { "a" "Rat" } { "b" "Rat" } { "y" "Rat" } }
  { "kernel" "math" } factor>lean ]
unit-test

! ---------- Stage 2: branches ----------
[ "def absRat (x : Rat) : Rat := (if (x < 0) then (x * -1) else x)" ]
[ ": abs-rat ( x -- y ) dup 0 < [ -1 * ] [ ] if ;"
  { { "x" "Rat" } { "y" "Rat" } }
  { "kernel" "math" "math.order" } factor>lean ]
unit-test

[ "def incIfPos (x : Rat) : Rat := (if (x > 0) then (x + 1) else x)" ]
[ ": inc-if-pos ( x -- y ) dup 0 > [ 1 + ] when ;"
  { { "x" "Rat" } { "y" "Rat" } }
  { "kernel" "math" "math.order" } factor>lean ]
unit-test

[ "def keepIfNeg (x : Rat) : Rat := (if (x < 0) then x else (x - 1))" ]
[ ": keep-if-neg ( x -- y ) dup 0 < [ 1 - ] unless ;"
  { { "x" "Rat" } { "y" "Rat" } }
  { "kernel" "math" "math.order" } factor>lean ]
unit-test

[ ": bad ( x -- y ) dup 0 < [ drop 0 ] [ drop ] if ;"
  { { "x" "Rat" } { "y" "Rat" } }
  { "kernel" "math" "math.order" } factor>lean ] must-fail

! ---------- Stage 2: bi / cleave / compose ----------
[ "def biTest (x : Rat) : Rat := ((x + 1) + (x * 2))" ]
[ ": bi-test ( x -- y ) [ 1 + ] [ 2 * ] bi + ;"
  { { "x" "Rat" } { "y" "Rat" } }
  { "combinators" "math" } factor>lean ]
unit-test

[ "def cleaveTest (x : Rat) : Rat := ((x + 1) + (x * 2))" ]
[ ": cleave-test ( x -- y ) { [ 1 + ] [ 2 * ] } cleave + ;"
  { { "x" "Rat" } { "y" "Rat" } }
  { "combinators" "math" } factor>lean ]
unit-test

[ "def composedTest (x : Rat) : Rat := ((x + 1) * 2)" ]
[ ": composed-test ( x -- y ) [ 1 + ] [ 2 * ] compose call ;"
  { { "x" "Rat" } { "y" "Rat" } }
  { "kernel" "combinators" "math" } factor>lean ]
unit-test

! ---------- Stage 2: filter and more sequence words ----------
[ "def positives (xs : List Rat) : List Rat := List.filter (fun x => decide ((x > 0))) xs" ]
[ ": positives ( xs -- ys ) [ 0 > ] filter ;"
  { { "xs" "List Rat" } { "ys" "List Rat" } }
  { "sequences" "math" "math.order" } factor>lean ]
unit-test

[ "def countNotes (phrase : Phrase) : Nat := List.length phrase" ]
[ ": count-notes ( phrase -- n ) length ;"
  { { "phrase" "Phrase" } { "n" "Nat" } } { "sequences" } factor>lean ]
unit-test

[ "def headNote (phrase : Phrase) : Note := List.head! phrase" ]
[ ": head-note ( phrase -- note ) first ;"
  { { "phrase" "Phrase" } { "note" "Note" } }
  { "sequences" } factor>lean ]
unit-test

[ "def tailNotes (phrase : Phrase) : Phrase := List.tail phrase" ]
[ ": tail-notes ( phrase -- phrase' ) rest ;"
  { { "phrase" "Phrase" } } { "sequences" } factor>lean ]
unit-test

[ "def secondNote (phrase : Phrase) : Note := List.getD phrase 1 ⟨1, 1⟩" ]
[ ": second-note ( phrase -- note ) 1 swap nth ;"
  { { "phrase" "Phrase" } { "note" "Note" } }
  { "kernel" "sequences" } factor>lean ]
unit-test

[ "def prependNote (note : Note) (phrase : Phrase) : Phrase := (note :: phrase)" ]
[ ": prepend-note ( note phrase -- phrase' ) cons ;"
  { { "note" "Note" } { "phrase" "Phrase" } }
  { "lists" "sequences" } factor>lean ]
unit-test

[ "def noNotes (phrase : Phrase) : Bool := List.isEmpty phrase" ]
[ ": no-notes ( phrase -- flag ) empty? ;"
  { { "phrase" "Phrase" } { "flag" "Bool" } }
  { "sequences" } factor>lean ]
unit-test

! ---------- Stage 2: type propagation through map ----------
[ "def lengths (voices : List Phrase) : List Nat := List.map (fun x => List.length x) voices" ]
[ ": lengths ( voices -- totals ) [ length ] map ;"
  { { "voices" "List Phrase" } { "totals" "List Nat" } }
  { "sequences" } factor>lean ]
unit-test

! ---------- Stage 2: min / mod ----------
[ "def smaller (a : Rat) (b : Rat) : Rat := min a b" ]
[ ": smaller ( a b -- y ) min ;"
  { { "a" "Rat" } { "b" "Rat" } { "y" "Rat" } }
  { "math.order" } factor>lean ]
unit-test

[ "def remNat (p : Nat) (q : Nat) : Nat := (p % q)" ]
[ ": rem-nat ( p q -- r ) mod ;"
  { { "p" "Nat" } { "q" "Nat" } { "r" "Nat" } }
  { "math" } factor>lean ]
unit-test

! ---------- Stage 3: L1 helpers (pure; Lean runs live in the E2E) ----------
[ { "note" "pitch" "totalDur" } ]
[ "def note (ratio : Rat) (dur : Rat) : Note := ⟨ ratio, dur ⟩\n\ndef pitch (note : Note) : Rat := Note.pitch note\n\ndef totalDur (phrase : Phrase) : Rat := 0" (def-names) ]
unit-test

[ "first | rfl | decide | simp [alpha, beta] | simp [alpha, beta, Rat.zero_add, Rat.add_zero]" ]
[ { "alpha" "beta" } (palette) ]
unit-test

[ "theorem law_x : ∀ (p : Phrase), retro (retro p) = p := by\n  first | rfl | decide | simp [retro] | simp [retro, Rat.zero_add, Rat.add_zero]\n#print axioms law_x" ]
[ H{ { "name" "law_x" }
     { "statement" "∀ (p : Phrase), retro (retro p) = p" } }
  { "retro" } (theorem-block) ]
unit-test

[ "theorem law_x : ∀ (p : Phrase), retro (retro p) = p := by\n  rfl\n#print axioms law_x" ]
[ H{ { "name" "law_x" }
     { "statement" "∀ (p : Phrase), retro (retro p) = p" }
     { "tactic" "rfl" } }
  { "retro" } (theorem-block) ]
unit-test

[ { "law_a" "law_c" } ]
[ "'law_a' does not depend on any axioms\n'law_b' depends on axioms: [propext, sorryAx]\n'law_c' depends on axioms: [propext, Quot.sound]"
  { "law_a" "law_b" "law_c" "law_d" } (proved-names) ]
unit-test

[ { "f.lean:3:5: error: bad" "f.lean:9:1: error: worse" } ]
[ "ok line\nf.lean:3:5: error: bad\njust a warning: something\nf.lean:9:1: error: worse" (error-lines) ]
unit-test

! ---------- Stage 4: L2 helpers (pure; Lean runs live in the E2E) ----------
[ "9/8" ] [ 9/8 (value>string) ] unit-test

[ "-3/2" ] [ -3/2 (value>string) ] unit-test

[ "4" ] [ 4 (value>string) ] unit-test

[ "true" ] [ t (value>string) ] unit-test

[ "[⟨1, 1⟩, ⟨9/8, 1⟩]" ]
[ { { 1 1 } { 9/8 1 } } (value>string) ]
unit-test

[ "[3/2, 27/16, 15/8, 3/2]" ]
[ { 3/2 27/16 15/8 3/2 } (value>string) ]
unit-test

[ "3/2" ] [ "(3 : Rat)/2" (normalize-lean) ] unit-test

[ "-3/2" ] [ "(-3 : Rat)/2" (normalize-lean) ] unit-test

[ "⟨9/8, 1⟩" ]
[ "{ pitch := (9 : Rat)/8, dur := 1 }" (normalize-lean) ]
unit-test

[ "[⟨1, 1⟩, ⟨9/8, 1⟩]" ]
[ "[{ pitch := 1, dur := 1 }, { pitch := (9 : Rat)/8, dur := 1 }]" (normalize-lean) ]
unit-test

[ "#eval (\"c1\", totalDur jacques1)" ]
[ H{ { "name" "c1" } { "lean" "totalDur jacques1" } } (eval-line) ]
unit-test

[ "9/8" ] [ 1.125 (value>string) ] unit-test

[ "1" ] [ 1.0 (value>string) ] unit-test

[ "-7/2" ] [ -3.5 (value>string) ] unit-test

! ---------- Stage 5: forms/optimize subset ----------
[ "def rep (phrase : Phrase) (n : Nat) : Phrase := List.flatten (List.replicate n phrase)" ]
[ ":: rep ( phrase n -- phrase' ) n [ phrase ] replicate concat ;"
  { { "phrase" "Phrase" } { "n" "Nat" } }
  { "kernel" "locals" "sequences" } factor>lean ]
unit-test

[ "def ratioPow (ratio : Rat) (k : Nat) : Rat := List.foldl (fun acc x => (acc * x)) 1 (List.replicate k ratio)" ]
[ ": (ratio^) ( ratio k -- r ) swap <array> 1 [ * ] reduce ;"
  { { "ratio" "Rat" } { "k" "Nat" } { "r" "Rat" } }
  { "kernel" "math" "sequences" } factor>lean ]
unit-test

[ "def applyAll (theme : Phrase) (quots : List (Phrase → Phrase)) : Phrase := List.flatten (([ theme ] ++ List.map (fun x => x theme) quots))" ]
[ ":: apply-all ( theme quots -- phrase ) theme 1array quots [ theme swap call ] map append concat ;"
  { { "theme" "Phrase" } { "quots" "List (Phrase → Phrase)" } { "phrase" "Phrase" } }
  { "combinators" "kernel" "locals" "sequences" } factor>lean ]
unit-test

[ "def hasNote (note : Note) (phrase : Phrase) : Bool := List.contains phrase note" ]
[ ": has-note ( note phrase -- flag ) member? ;"
  { { "note" "Note" } { "phrase" "Phrase" } { "flag" "Bool" } }
  { "sequences" } factor>lean ]
unit-test

[ "def pos (note : Note) (phrase : Phrase) : Nat := List.idxOf note phrase" ]
[ ": pos ( note phrase -- n ) index ;"
  { { "note" "Note" } { "phrase" "Phrase" } { "n" "Nat" } }
  { "sequences" } factor>lean ]
unit-test

[ "def addNote (phrase : Phrase) (note : Note) : Phrase := List.concat phrase note" ]
[ ": add-note ( phrase note -- phrase' ) suffix ;"
  { { "phrase" "Phrase" } { "note" "Note" } }
  { "sequences" } factor>lean ]
unit-test

[ "def countList (n : Nat) : List Nat := List.range n" ]
[ ": count-list ( n -- ns ) <iota> ;"
  { { "n" "Nat" } { "ns" "List Nat" } }
  { "sequences" } factor>lean ]
unit-test

[ "def copies (n : Nat) (note : Note) : Phrase := List.replicate n note" ]
[ ": copies ( n note -- phrase ) <array> ;"
  { { "n" "Nat" } { "note" "Note" } { "phrase" "Phrase" } }
  { "sequences" } factor>lean ]
unit-test

[ "def yes : Bool := true" ]
[ ": yes ( -- flag ) t ;"
  { { "flag" "Bool" } }
  { "kernel" } factor>lean ]
unit-test

[ "def noNotes (phrase : Phrase) : Bool := not (List.isEmpty phrase)" ]
[ ": no-notes ( phrase -- flag ) empty? not ;"
  { { "phrase" "Phrase" } { "flag" "Bool" } }
  { "kernel" "sequences" } factor>lean ]
unit-test

[ { "[1, 2]" "[⟨2, 1⟩, ⟨3, 1⟩]" } ]
[ "(\"small\", [1, 2])\n(\"big\",\n [{ pitch := 2, dur := 1 }, { pitch := 3, dur := 1 }])"
  { H{ { "name" "small" } } H{ { "name" "big" } } } (lean-values) ]
unit-test
