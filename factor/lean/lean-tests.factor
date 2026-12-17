USING: assocs factor.lean factor.lean.private kernel sequences strings
tools.test ;
IN: factor.lean.tests

! Generated Lean now embeds the bridge prelude (Stage 7a); exact-text
! tests compare the generated definitions after the separator.
: factor>lean-defs ( string types vocabs -- defs )
    factor>lean (strip-bridge-prelude) ;

: factor-file>lean-defs ( path types -- defs )
    factor-file>lean (strip-bridge-prelude) ;

: music-types ( -- types )
    { { "ratio" "Rat" } { "dur" "Rat" } { "factor" "Rat" }
      { "base" "Rat" } { "note" "Note" } { "phrase" "Phrase" }
      { "voices" "List Phrase" } { "freq" "Rat" }
      { "freqs" "List Rat" } } ;

! Single definitions: reverse and append need no other project words.
[ "def retro (phrase : Phrase) : Phrase := List.reverse phrase" ]
[ ": retro ( phrase -- phrase' ) reverse ;"
  { { "phrase" "Phrase" } } { "sequences" } factor>lean-defs ]
unit-test

[ "def seq (phrase1 : Phrase) (phrase2 : Phrase) : Phrase := (phrase1 ++ phrase2)" ]
[ ": seq ( phrase phrase -- phrase' ) append ;"
  { { "phrase" "Phrase" } } { "sequences" } factor>lean-defs ]
unit-test

! A real Factor word outside the subset is reported, not translated.
[ ": bogus ( phrase -- dur ) length ;"
  { { "phrase" "Phrase" } { "dur" "Rat" } } { "sequences" }
  factor>lean-defs ] must-fail

! The whole music vocabulary, translated in file order so that later
! words can use the ones already translated.
[ "def note (ratio : Rat) (dur : Rat) : Note := ⟨ ratio, dur ⟩\n\ndef pitch (note : Note) : Rat := Note.pitch note\n\ndef dur (note : Note) : Rat := Note.dur note\n\ndef transposeNote (note : Note) (ratio : Rat) : Note := ⟨ (pitch note * ratio), dur note ⟩\n\ndef stretchNote (note : Note) (factor : Rat) : Note := ⟨ pitch note, (dur note * factor) ⟩\n\ndef seq (phrase1 : Phrase) (phrase2 : Phrase) : Phrase := (phrase1 ++ phrase2)\n\ndef par (phrase1 : Phrase) (phrase2 : Phrase) : List Phrase := [ phrase1, phrase2 ]\n\ndef up (phrase : Phrase) (ratio : Rat) : Phrase := List.map (fun n => transposeNote n ratio) phrase\n\ndef augment (phrase : Phrase) (factor : Rat) : Phrase := List.map (fun n => stretchNote n factor) phrase\n\ndef retro (phrase : Phrase) : Phrase := List.reverse phrase\n\ndef freqOf (note : Note) (base : Rat) : Rat := (pitch note * base)\n\ndef totalDur (phrase : Phrase) : Rat := List.foldl (fun acc n => (acc + dur n)) 0 phrase\n\ndef freqs (phrase : Phrase) (base : Rat) : List Rat := List.map (fun n => freqOf n base) phrase" ]
[ "music/music.factor" music-types factor-file>lean-defs ]
unit-test

! ---------- Stage 2: shuffles ----------
[ "def square (x : Rat) : Rat := (x * x)" ]
[ ": square ( x -- y ) dup * ;"
  { { "x" "Rat" } { "y" "Rat" } } { "kernel" "math" } factor>lean-defs ]
unit-test

[ "def swapSub (a : Rat) (b : Rat) : Rat := (b - a)" ]
[ ": swap-sub ( a b -- y ) swap - ;"
  { { "a" "Rat" } { "b" "Rat" } { "y" "Rat" } }
  { "kernel" "math" } factor>lean-defs ]
unit-test

[ "def overTest (a : Rat) (b : Rat) : Rat := (a + (b * a))" ]
[ ": over-test ( a b -- y ) over * + ;"
  { { "a" "Rat" } { "b" "Rat" } { "y" "Rat" } }
  { "kernel" "math" } factor>lean-defs ]
unit-test

[ "def rotTest (a : Rat) (b : Rat) (c : Rat) : Rat := (b + (c + a))" ]
[ ": rot-test ( a b c -- y ) rot + + ;"
  { { "a" "Rat" } { "b" "Rat" } { "c" "Rat" } { "y" "Rat" } }
  { "kernel" "math" } factor>lean-defs ]
unit-test

[ "def nipTest (a : Rat) (b : Rat) (c : Rat) : Rat := (a + c)" ]
[ ": nip-test ( a b c -- y ) nip + ;"
  { { "a" "Rat" } { "b" "Rat" } { "c" "Rat" } { "y" "Rat" } }
  { "kernel" "math" } factor>lean-defs ]
unit-test

[ "def tuckTest (a : Rat) (b : Rat) : Rat := (b * (a + b))" ]
[ ": tuck-test ( a b -- y ) tuck + * ;"
  { { "a" "Rat" } { "b" "Rat" } { "y" "Rat" } }
  { "kernel" "math" } factor>lean-defs ]
unit-test

[ "def pickTest (a : Rat) (b : Rat) (c : Rat) : Rat := (a + (b + (c + a)))" ]
[ ": pick-test ( a b c -- y ) pick + + + ;"
  { { "a" "Rat" } { "b" "Rat" } { "c" "Rat" } { "y" "Rat" } }
  { "kernel" "math" } factor>lean-defs ]
unit-test

[ "def dup2Test (a : Rat) (b : Rat) : Rat := (a * (b * (a * b)))" ]
[ ": dup2-test ( a b -- y ) 2dup * * * ;"
  { { "a" "Rat" } { "b" "Rat" } { "y" "Rat" } }
  { "kernel" "math" } factor>lean-defs ]
unit-test

! ---------- Stage 2: branches ----------
[ "def absRat (x : Rat) : Rat := (if (x < 0) then (x * -1) else x)" ]
[ ": abs-rat ( x -- y ) dup 0 < [ -1 * ] [ ] if ;"
  { { "x" "Rat" } { "y" "Rat" } }
  { "kernel" "math" "math.order" } factor>lean-defs ]
unit-test

[ "def incIfPos (x : Rat) : Rat := (if (x > 0) then (x + 1) else x)" ]
[ ": inc-if-pos ( x -- y ) dup 0 > [ 1 + ] when ;"
  { { "x" "Rat" } { "y" "Rat" } }
  { "kernel" "math" "math.order" } factor>lean-defs ]
unit-test

[ "def keepIfNeg (x : Rat) : Rat := (if (x < 0) then x else (x - 1))" ]
[ ": keep-if-neg ( x -- y ) dup 0 < [ 1 - ] unless ;"
  { { "x" "Rat" } { "y" "Rat" } }
  { "kernel" "math" "math.order" } factor>lean-defs ]
unit-test

[ ": bad ( x -- y ) dup 0 < [ drop 0 ] [ drop ] if ;"
  { { "x" "Rat" } { "y" "Rat" } }
  { "kernel" "math" "math.order" } factor>lean-defs ] must-fail

! ---------- Stage 2: bi / cleave / compose ----------
[ "def biTest (x : Rat) : Rat := ((x + 1) + (x * 2))" ]
[ ": bi-test ( x -- y ) [ 1 + ] [ 2 * ] bi + ;"
  { { "x" "Rat" } { "y" "Rat" } }
  { "combinators" "math" } factor>lean-defs ]
unit-test

[ "def cleaveTest (x : Rat) : Rat := ((x + 1) + (x * 2))" ]
[ ": cleave-test ( x -- y ) { [ 1 + ] [ 2 * ] } cleave + ;"
  { { "x" "Rat" } { "y" "Rat" } }
  { "combinators" "math" } factor>lean-defs ]
unit-test

[ "def composedTest (x : Rat) : Rat := ((x + 1) * 2)" ]
[ ": composed-test ( x -- y ) [ 1 + ] [ 2 * ] compose call ;"
  { { "x" "Rat" } { "y" "Rat" } }
  { "kernel" "combinators" "math" } factor>lean-defs ]
unit-test

! ---------- Stage 2: filter and more sequence words ----------
[ "def positives (xs : List Rat) : List Rat := List.filter (fun x => decide ((x > 0))) xs" ]
[ ": positives ( xs -- ys ) [ 0 > ] filter ;"
  { { "xs" "List Rat" } { "ys" "List Rat" } }
  { "sequences" "math" "math.order" } factor>lean-defs ]
unit-test

[ "def countNotes (phrase : Phrase) : Nat := List.length phrase" ]
[ ": count-notes ( phrase -- n ) length ;"
  { { "phrase" "Phrase" } { "n" "Nat" } } { "sequences" } factor>lean-defs ]
unit-test

[ "def headNote (phrase : Phrase) : Note := List.head! phrase" ]
[ ": head-note ( phrase -- note ) first ;"
  { { "phrase" "Phrase" } { "note" "Note" } }
  { "sequences" } factor>lean-defs ]
unit-test

[ "def tailNotes (phrase : Phrase) : Phrase := List.tail phrase" ]
[ ": tail-notes ( phrase -- phrase' ) rest ;"
  { { "phrase" "Phrase" } } { "sequences" } factor>lean-defs ]
unit-test

[ "def secondNote (phrase : Phrase) : Note := List.getD phrase 1 ⟨1, 1⟩" ]
[ ": second-note ( phrase -- note ) 1 swap nth ;"
  { { "phrase" "Phrase" } { "note" "Note" } }
  { "kernel" "sequences" } factor>lean-defs ]
unit-test

[ "def prependNote (note : Note) (phrase : Phrase) : Phrase := (note :: phrase)" ]
[ ": prepend-note ( note phrase -- phrase' ) cons ;"
  { { "note" "Note" } { "phrase" "Phrase" } }
  { "lists" "sequences" } factor>lean-defs ]
unit-test

[ "def noNotes (phrase : Phrase) : Bool := List.isEmpty phrase" ]
[ ": no-notes ( phrase -- flag ) empty? ;"
  { { "phrase" "Phrase" } { "flag" "Bool" } }
  { "sequences" } factor>lean-defs ]
unit-test

! ---------- Stage 2: type propagation through map ----------
[ "def lengths (voices : List Phrase) : List Nat := List.map (fun x => List.length x) voices" ]
[ ": lengths ( voices -- totals ) [ length ] map ;"
  { { "voices" "List Phrase" } { "totals" "List Nat" } }
  { "sequences" } factor>lean-defs ]
unit-test

! ---------- Stage 2: min / mod ----------
[ "def smaller (a : Rat) (b : Rat) : Rat := min a b" ]
[ ": smaller ( a b -- y ) min ;"
  { { "a" "Rat" } { "b" "Rat" } { "y" "Rat" } }
  { "math.order" } factor>lean-defs ]
unit-test

[ "def remNat (p : Nat) (q : Nat) : Nat := (p % q)" ]
[ ": rem-nat ( p q -- r ) mod ;"
  { { "p" "Nat" } { "q" "Nat" } { "r" "Nat" } }
  { "math" } factor>lean-defs ]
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
  { "kernel" "locals" "sequences" } factor>lean-defs ]
unit-test

[ "def ratioPow (ratio : Rat) (k : Nat) : Rat := List.foldl (fun acc x => (acc * x)) 1 (List.replicate k ratio)" ]
[ ": (ratio^) ( ratio k -- r ) swap <array> 1 [ * ] reduce ;"
  { { "ratio" "Rat" } { "k" "Nat" } { "r" "Rat" } }
  { "kernel" "math" "sequences" } factor>lean-defs ]
unit-test

[ "def applyAll (theme : Phrase) (quots : List (Phrase → Phrase)) : Phrase := List.flatten (([ theme ] ++ List.map (fun x => x theme) quots))" ]
[ ":: apply-all ( theme quots -- phrase ) theme 1array quots [ theme swap call ] map append concat ;"
  { { "theme" "Phrase" } { "quots" "List (Phrase → Phrase)" } { "phrase" "Phrase" } }
  { "combinators" "kernel" "locals" "sequences" } factor>lean-defs ]
unit-test

[ "def hasNote (note : Note) (phrase : Phrase) : Bool := List.contains phrase note" ]
[ ": has-note ( note phrase -- flag ) member? ;"
  { { "note" "Note" } { "phrase" "Phrase" } { "flag" "Bool" } }
  { "sequences" } factor>lean-defs ]
unit-test

[ "def pos (note : Note) (phrase : Phrase) : Nat := List.idxOf note phrase" ]
[ ": pos ( note phrase -- n ) index ;"
  { { "note" "Note" } { "phrase" "Phrase" } { "n" "Nat" } }
  { "sequences" } factor>lean-defs ]
unit-test

[ "def addNote (phrase : Phrase) (note : Note) : Phrase := List.concat phrase note" ]
[ ": add-note ( phrase note -- phrase' ) suffix ;"
  { { "phrase" "Phrase" } { "note" "Note" } }
  { "sequences" } factor>lean-defs ]
unit-test

[ "def countList (n : Nat) : List Nat := List.range n" ]
[ ": count-list ( n -- ns ) <iota> ;"
  { { "n" "Nat" } { "ns" "List Nat" } }
  { "sequences" } factor>lean-defs ]
unit-test

[ "def copies (n : Nat) (note : Note) : Phrase := List.replicate n note" ]
[ ": copies ( n note -- phrase ) <array> ;"
  { { "n" "Nat" } { "note" "Note" } { "phrase" "Phrase" } }
  { "sequences" } factor>lean-defs ]
unit-test

[ "def yes : Bool := true" ]
[ ": yes ( -- flag ) t ;"
  { { "flag" "Bool" } }
  { "kernel" } factor>lean-defs ]
unit-test

[ "def noNotes (phrase : Phrase) : Bool := not (List.isEmpty phrase)" ]
[ ": no-notes ( phrase -- flag ) empty? not ;"
  { { "phrase" "Phrase" } { "flag" "Bool" } }
  { "kernel" "sequences" } factor>lean-defs ]
unit-test

[ { "[1, 2]" "[⟨2, 1⟩, ⟨3, 1⟩]" } ]
[ "(\"small\", [1, 2])\n(\"big\",\n [{ pitch := 2, dur := 1 }, { pitch := 3, dur := 1 }])"
  { H{ { "name" "small" } } H{ { "name" "big" } } } (lean-values) ]
unit-test

! ---------- Stage 7a: sequence / assoc / numeric ----------
[ "def sortedRats (xs : List Rat) : List Rat := List.mergeSort xs (fun a b => decide ((a ≤ b)))" ]
[ ": sorted-rats ( xs -- ys ) sort ;"
  { { "xs" "List Rat" } { "ys" "List Rat" } } { "sorting" }
  factor>lean-defs ]
unit-test

[ "def sortedDesc (xs : List Rat) : List Rat := List.mergeSort xs (fun a1 b2 => (fun a b => decide ((a ≤ b))) b2 a1)" ]
[ ": sorted-desc ( xs -- ys ) inv-sort ;"
  { { "xs" "List Rat" } { "ys" "List Rat" } } { "sorting" }
  factor>lean-defs ]
unit-test

[ "def byFirst (pairs : List (Rat × String)) : List (Rat × String) := List.mergeSort pairs (fun a1 b2 => (fun a b => decide ((a ≤ b))) ((fun x => Prod.fst x) a1) ((fun x => Prod.fst x) b2))" ]
[ ": by-first ( pairs -- sorted ) [ first ] sort-by ;"
  { { "pairs" "List (Rat × String)" }
    { "sorted" "List (Rat × String)" } }
  { "sorting" "sequences" } factor>lean-defs ]
unit-test

[ "def grouped (xs : List Rat) (k : Nat) : List (List Rat) := chunk k xs" ]
[ ": grouped ( xs k -- groups ) group ;"
  { { "xs" "List Rat" } { "k" "Nat" } { "groups" "List (List Rat)" } }
  { "grouping" } factor>lean-defs ]
unit-test

[ "def ceilOf (x : Rat) : Int := ratCeil x" ]
[ ": ceil-of ( x -- m ) ceiling ;"
  { { "x" "Rat" } { "m" "Int" } } { "math.functions" }
  factor>lean-defs ]
unit-test

[ "def lookup (key : String) (table : List (String × Rat)) : Option Rat := assocAt key table" ]
[ ": lookup ( key table -- ov ) at ;"
  { { "key" "String" } { "table" "Assoc String Rat" }
    { "ov" "Option Rat" } }
  { "assocs" } factor>lean-defs ]
unit-test

[ "def lookupOr (key : String) (table : List (String × Rat)) : Rat := (if Option.isSome (assocAt key table) then Option.getD (assocAt key table) 0 else 0)" ]
[ ": lookup-or ( key table -- v ) at* [ ] [ drop 0 ] if ;"
  { { "key" "String" } { "table" "Assoc String Rat" }
    { "v" "Rat" } }
  { "assocs" "kernel" } factor>lean-defs ]
unit-test

[ "def present? (key : String) (table : List (String × Rat)) : Bool := (match assocAt key table with | some _ => true | none => false)" ]
[ ":: present? ( key table -- flag ) key table at [ t ] [ f ] if ;"
  { { "key" "String" } { "table" "Assoc String Rat" }
    { "flag" "Bool" } }
  { "assocs" "kernel" "locals" } factor>lean-defs ]
unit-test

[ "def bump (table : List (String × Rat)) : List (String × Rat) := assocMap (fun k v => ⟨ k, (v + 1) ⟩) table" ]
[ ": bump ( table -- table' ) [ 1 + ] assoc-map ;"
  { { "table" "Assoc String Rat" } }
  { "assocs" "math" } factor>lean-defs ]
unit-test

[ "def table : List (String × Rat) := [ ⟨ \"a\", 1 ⟩, ⟨ \"b\", 2 ⟩ ]" ]
[ ": table ( -- table ) { { \"a\" 1 } { \"b\" 2 } } ;"
  { { "table" "Assoc String Rat" } } { "kernel" }
  factor>lean-defs ]
unit-test

[ "def indexed (xs : List Rat) : List Rat := List.mapIdx (fun i x => (x + (i : Rat))) xs" ]
[ ": indexed ( xs -- ys ) [ + ] map-index ;"
  { { "xs" "List Rat" } { "ys" "List Rat" } }
  { "sequences" "math" } factor>lean-defs ]
unit-test

[ "def findTwo (xs : List Rat) : Option Rat := Option.map Prod.snd (findOpt (fun x => decide ((x = 2))) xs)" ]
[ ": find-two ( xs -- ov ) [ 2 = ] find nip ;"
  { { "xs" "List Rat" } { "ov" "Option Rat" } }
  { "sequences" "kernel" "math" } factor>lean-defs ]
unit-test

[ "def remInt (a : Int) (b : Int) : Int := Int.tmod a b" ]
[ ": rem-int ( a b -- r ) mod ;"
  { { "a" "Int" } { "b" "Int" } { "r" "Int" } } { "math" }
  factor>lean-defs ]
unit-test

[ "def sortedLists (xss : List (List Rat)) : List (List Rat) := List.mergeSort xss (lexLe (fun a b => decide ((a ≤ b))))" ]
[ ": sorted-lists ( xss -- yss ) sort ;"
  { { "xss" "List (List Rat)" } { "yss" "List (List Rat)" } }
  { "sorting" } factor>lean-defs ]
unit-test

! The bridge prelude is embedded with a hash comment and separator.
[ t ]
[ ": sorted-rats ( xs -- ys ) sort ;"
  { { "xs" "List Rat" } { "ys" "List Rat" } } { "sorting" }
  factor>lean
  dup "hash: fnv1a64:" subseq-of?
  swap "def chunk" subseq-of? and ]
unit-test

! Deliberately untranslated words are reported with a reason.
[ ":: bad ( xs -- ys ) 9 0 xs set-nth xs ;"
  { { "xs" "List Rat" } { "ys" "List Rat" } }
  { "sequences" "locals" } factor>lean-defs ] must-fail

[ ": bad2 ( xs -- ys ) [ <=> ] sort-with ;"
  { { "xs" "List Rat" } { "ys" "List Rat" } }
  { "sorting" "math.order" } factor>lean-defs ] must-fail
