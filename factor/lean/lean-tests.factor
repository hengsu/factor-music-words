USING: accessors arrays assocs classes.tuple factor.lean factor.lean.private
io.files io.pathnames kernel locals math math.order namespaces sequences
vocabs vocabs.loader sequences.generalizations strings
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

! Direct call of a quotation-typed slot (companion Ch.3
! §3.5 regression): the codomain must come out as a string,
! not a slice, or the output-type check fails with
! "got Phrase, want Phrase".
[ "def applyQuot (phrase : Phrase) (quot : Phrase → Phrase) : Phrase := quot phrase" ]
[ ":: apply-quot ( phrase quot -- phrase ) phrase quot call( a -- b ) ;"
  { { "phrase" "Phrase" } { "quot" "Phrase → Phrase" }
    { "a" "Phrase" } { "b" "Phrase" } }
  { "kernel" "locals" } factor>lean-defs ]
unit-test

! A curried quotation keeps its remaining arrows: only the
! first arrow separates domain from codomain.
[ "def applyFirst (x : Rat) (quot : Rat → Rat → Rat) : Rat → Rat := quot x" ]
[ ":: apply-first ( x quot -- f ) x quot call( a -- b ) ;"
  { { "x" "Rat" } { "quot" "Rat → Rat → Rat" } { "f" "Rat → Rat" }
    { "a" "Rat" } { "b" "Rat" } }
  { "kernel" "locals" } factor>lean-defs ]
unit-test

! A genuinely wrong codomain still fails, naming both types.
[ "output type mismatch in word: apply-quot (got Rat, want Phrase)" ]
[ [ ":: apply-quot ( phrase quot -- phrase ) phrase quot call( a -- b ) ;"
    { { "phrase" "Phrase" } { "quot" "Phrase → Rat" }
      { "a" "Phrase" } { "b" "Rat" } }
    { "kernel" "locals" } factor>lean-defs ]
  [ ] recover ]
unit-test

[ "def hasNote (note : Note) (phrase : Phrase) : Bool := List.contains phrase note" ]
[ ": has-note ( note phrase -- flag ) member? ;"
  { { "note" "Note" } { "phrase" "Phrase" } { "flag" "Bool" } }
  { "sequences" } factor>lean-defs ]
unit-test

[ "def pos (note : Note) (phrase : Phrase) : Option Nat := indexOpt note phrase" ]
[ ": pos ( note phrase -- ov ) index ;"
  { { "note" "Note" } { "phrase" "Phrase" } { "ov" "Option Nat" } }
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

[ "def byFirst (pairs : List (Rat × (List Nat))) : List (Rat × (List Nat)) := List.mergeSort pairs (fun a1 b2 => (fun a b => decide ((a ≤ b))) ((fun x => Prod.fst x) a1) ((fun x => Prod.fst x) b2))" ]
[ ": by-first ( pairs -- sorted ) [ first ] sort-by ;"
  { { "pairs" "List (Rat × (List Nat))" }
    { "sorted" "List (Rat × (List Nat))" } }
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

[ "def lookup (key : List Nat) (table : List ((List Nat) × Rat)) : Option Rat := assocAt key table" ]
[ ": lookup ( key table -- ov ) at ;"
  { { "key" "String" } { "table" "Assoc String Rat" }
    { "ov" "Option Rat" } }
  { "assocs" } factor>lean-defs ]
unit-test

[ "def lookupOr (key : List Nat) (table : List ((List Nat) × Rat)) : Rat := (if Option.isSome (assocAt key table) then Option.getD (assocAt key table) 0 else 0)" ]
[ ": lookup-or ( key table -- v ) at* [ ] [ drop 0 ] if ;"
  { { "key" "String" } { "table" "Assoc String Rat" }
    { "v" "Rat" } }
  { "assocs" "kernel" } factor>lean-defs ]
unit-test

[ "def present? (key : List Nat) (table : List ((List Nat) × Rat)) : Bool := (match assocAt key table with | some _ => true | none => false)" ]
[ ":: present? ( key table -- flag ) key table at [ t ] [ f ] if ;"
  { { "key" "String" } { "table" "Assoc String Rat" }
    { "flag" "Bool" } }
  { "assocs" "kernel" "locals" } factor>lean-defs ]
unit-test

[ "def bump (table : List ((List Nat) × Rat)) : List ((List Nat) × Rat) := assocMap (fun k v => ⟨ k, (v + 1) ⟩) table" ]
[ ": bump ( table -- table' ) [ 1 + ] assoc-map ;"
  { { "table" "Assoc String Rat" } }
  { "assocs" "math" } factor>lean-defs ]
unit-test

[ "def table : List ((List Nat) × Rat) := [ ⟨ (str \"a\"), 1 ⟩, ⟨ (str \"b\"), 2 ⟩ ]" ]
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

! Ordering symbols: <=> and +lt+/+eq+/+gt+ model as Lean
! Ordering over the same comparator table as sort;
! sort-with/inv-sort-with sort by leOfCompare of the comparator
! lambda.  (This replaces the Stage 7a deferral must-fail.)
[ "def cmpNum (x : Rat) (y : Rat) : Ordering := ordOfLe (fun a b => decide ((a ≤ b))) x y" ]
[ ": cmp-num ( x y -- o ) <=> ;"
  { { "x" "Rat" } { "y" "Rat" } { "o" "Ordering" } }
  { "math.order" } factor>lean-defs ]
unit-test

[ "def before? (x : Rat) (y : Rat) : Bool := decide ((ordOfLe (fun a b => decide ((a ≤ b))) x y = Ordering.lt))" ]
[ ": before? ( x y -- ? ) <=> +lt+ = ;"
  { { "x" "Rat" } { "y" "Rat" } { "?" "Bool" } }
  { "kernel" "math.order" } factor>lean-defs ]
unit-test

[ "def desc (xs : List Rat) : List Rat := List.mergeSort xs (leOfCompare (fun a b => ordOfLe (fun a1 b2 => decide ((a1 ≤ b2))) b a))" ]
[ ": desc ( xs -- ys ) [ swap <=> ] sort-with ;"
  { { "xs" "List Rat" } { "ys" "List Rat" } }
  { "kernel" "sorting" "math.order" } factor>lean-defs ]
unit-test

[ "def descInv (xs : List Rat) : List Rat := List.mergeSort xs (leOfCompare (fun a3 b4 => (fun a b => ordOfLe (fun a1 b2 => decide ((a1 ≤ b2))) a b) b4 a3))" ]
[ ": desc-inv ( xs -- ys ) [ <=> ] inv-sort-with ;"
  { { "xs" "List Rat" } { "ys" "List Rat" } }
  { "sorting" "math.order" } factor>lean-defs ]
unit-test

[ "def signs : List Ordering := [ Ordering.lt, Ordering.eq, Ordering.gt ]" ]
[ ": signs ( -- os ) { +lt+ +eq+ +gt+ } ;"
  { { "os" "List Ordering" } } { "kernel" "math.order" }
  factor>lean-defs ]
unit-test

[ "def cmpStr (s : List Nat) (t : List Nat) : Ordering := ordOfLe (lexLe (fun a b => decide ((a ≤ b)))) s t" ]
[ ": cmp-str ( s t -- o ) <=> ;"
  { { "s" "String" } { "t" "String" } { "o" "Ordering" } }
  { "math.order" } factor>lean-defs ]
unit-test

[ "def cmpList (xs : List Rat) (ys : List Rat) : Ordering := ordOfLe (lexLe (fun a b => decide ((a ≤ b)))) xs ys" ]
[ ": cmp-list ( xs ys -- o ) <=> ;"
  { { "xs" "List Rat" } { "ys" "List Rat" } { "o" "Ordering" } }
  { "math.order" } factor>lean-defs ]
unit-test

! Diff-test rendering of order symbols matches Lean's atom.
[ "Ordering.lt" ] [ +lt+ (value>string) ] unit-test
[ "Ordering.gt" ] [ +gt+ (value>string) ] unit-test

! Bool has no order in Factor (measured: f t <=> and sorting
! booleans error), so Bool ordering is reported, not modelled.
[ ": bad3 ( bs -- cs ) sort ;"
  { { "bs" "List Bool" } { "cs" "List Bool" } }
  { "sorting" } factor>lean-defs ] must-fail

[ ": bad4 ( a b -- o ) <=> ;"
  { { "a" "Bool" } { "b" "Bool" } { "o" "Ordering" } }
  { "math.order" } factor>lean-defs ] must-fail

! A sort-with comparator must return an order symbol.
[ ": bad5 ( xs -- ys ) [ < ] sort-with ;"
  { { "xs" "List Rat" } { "ys" "List Rat" } }
  { "sorting" "math" } factor>lean-defs ] must-fail

! Order symbols themselves have no < in Factor (measured).
[ ": bad6 ( o p -- ? ) < ;"
  { { "o" "Ordering" } { "p" "Ordering" } { "?" "Bool" } }
  { "math" } factor>lean-defs ] must-fail

! ---------- Stage 7b: structural recursion ----------
! List recursion, :: form: branch on empty?, call on rest.
[ "def listSum (xs : List Nat) : Nat :=\n  match xs with\n  | [] => 0\n  | xsHead :: xs' => (xsHead + listSum xs')" ]
[ ":: list-sum ( xs -- s ) xs empty? [ 0 ] [ xs first xs rest list-sum + ] if ;"
  { { "xs" "List Nat" } { "s" "Nat" } }
  { "kernel" "locals" "sequences" "math" } factor>lean-defs ]
unit-test

! List recursion, : form (dup/shuffle style).
[ "def listSum2 (xs : List Nat) : Nat :=\n  match xs with\n  | [] => 0\n  | xsHead :: xs' => (xsHead + listSum2 xs')" ]
[ ": list-sum2 ( xs -- s ) dup empty? [ drop 0 ] [ dup first swap rest list-sum2 + ] if ;"
  { { "xs" "List Nat" } { "s" "Nat" } }
  { "kernel" "sequences" "math" } factor>lean-defs ]
unit-test

! The rondo shape: recursion on the second argument, the first
! passed unchanged (candidate selection tries refrain first and
! rejects it because the call does not pass its rest).
[ "def interleaveRefrain (refrain : Phrase) (episodes : List Phrase) : Phrase :=\n  match episodes with\n  | [] => refrain\n  | episodesHead :: episodes' => ((refrain ++ episodesHead) ++ interleaveRefrain refrain episodes')" ]
[ ":: interleave-refrain ( refrain episodes -- phrase ) episodes empty? [ refrain ] [ refrain episodes first append refrain episodes rest interleave-refrain append ] if ;"
  { { "refrain" "Phrase" } { "episodes" "List Phrase" }
    { "phrase" "Phrase" } }
  { "kernel" "locals" "sequences" } factor>lean-defs ]
unit-test

! Equivalent branch tests: empty? not, and length zero?.
[ "def listSum3 (xs : List Nat) : Nat :=\n  match xs with\n  | [] => 0\n  | xsHead :: xs' => (xsHead + listSum3 xs')" ]
[ ":: list-sum3 ( xs -- s ) xs empty? not [ xs first xs rest list-sum3 + ] [ 0 ] if ;"
  { { "xs" "List Nat" } { "s" "Nat" } }
  { "kernel" "locals" "sequences" "math" } factor>lean-defs ]
unit-test

[ "def listSum4 (xs : List Nat) : Nat :=\n  match xs with\n  | [] => 0\n  | xsHead :: xs' => (xsHead + listSum4 xs')" ]
[ ":: list-sum4 ( xs -- s ) xs length zero? [ 0 ] [ xs first xs rest list-sum4 + ] if ;"
  { { "xs" "List Nat" } { "s" "Nat" } }
  { "kernel" "locals" "sequences" "math" } factor>lean-defs ]
unit-test

! An accumulator argument may change in the recursive call.
[ "def sumAcc (xs : List Nat) (acc : Nat) : Nat :=\n  match xs with\n  | [] => acc\n  | xsHead :: xs' => sumAcc xs' ((acc + xsHead))" ]
[ ":: sum-acc ( xs acc -- s ) xs empty? [ acc ] [ xs rest acc xs first + sum-acc ] if ;"
  { { "xs" "List Nat" } { "acc" "Nat" } { "s" "Nat" } }
  { "kernel" "locals" "sequences" "math" } factor>lean-defs ]
unit-test

! Nat recursion, :: form: branch on zero?, call on 1 -.
[ "def sumTo (n : Nat) : Nat :=\n  match n with\n  | 0 => 0\n  | n' + 1 => ((n' + 1) + sumTo n')" ]
[ ":: sum-to ( n -- s ) n zero? [ 0 ] [ n n 1 - sum-to + ] if ;"
  { { "n" "Nat" } { "s" "Nat" } }
  { "kernel" "locals" "math" } factor>lean-defs ]
unit-test

! Nat recursion, : form, and the unless variant.
[ "def sumTo2 (n : Nat) : Nat :=\n  match n with\n  | 0 => 0\n  | n' + 1 => ((n' + 1) + sumTo2 n')" ]
[ ": sum-to2 ( n -- s ) dup zero? [ drop 0 ] [ dup 1 - sum-to2 + ] if ;"
  { { "n" "Nat" } { "s" "Nat" } }
  { "kernel" "math" } factor>lean-defs ]
unit-test

[ "def sumTo3 (n : Nat) : Nat :=\n  match n with\n  | 0 => 0\n  | n' + 1 => ((n' + 1) + sumTo3 n')" ]
[ ": sum-to3 ( n -- s ) dup zero? [ dup 1 - sum-to3 + ] unless ;"
  { { "n" "Nat" } { "s" "Nat" } }
  { "kernel" "combinators" "math" } factor>lean-defs ]
unit-test

! Unsupported recursion shapes are reported, not translated:
! call not on the rest, call in the base case, call inside a
! quotation that becomes a lambda, Nat call not on the
! predecessor, and no list/Nat argument to recurse on.
[ ":: bad-rec ( xs -- s ) xs empty? [ 0 ] [ xs bad-rec ] if ;"
  { { "xs" "List Nat" } { "s" "Nat" } }
  { "kernel" "locals" "sequences" "math" }
  factor>lean-defs ] must-fail

[ ":: bad-rec2 ( xs -- s ) xs empty? [ xs rest bad-rec2 ] [ 0 ] if ;"
  { { "xs" "List Nat" } { "s" "Nat" } }
  { "kernel" "locals" "sequences" "math" }
  factor>lean-defs ] must-fail

[ ":: bad-rec3 ( xs -- ys ) xs empty? [ xs ] [ xs [ drop xs rest bad-rec3 length ] map ] if ;"
  { { "xs" "List Nat" } { "ys" "List Nat" } }
  { "kernel" "locals" "sequences" }
  factor>lean-defs ] must-fail

[ ":: bad-rec4 ( n -- s ) n zero? [ 0 ] [ n bad-rec4 ] if ;"
  { { "n" "Nat" } { "s" "Nat" } }
  { "kernel" "locals" "math" }
  factor>lean-defs ] must-fail

[ ":: bad-rec5 ( x -- y ) x zero? [ 0 ] [ x 1 - bad-rec5 ] if ;"
  { { "x" "Rat" } { "y" "Rat" } }
  { "kernel" "locals" "math" }
  factor>lean-defs ] must-fail

! An empty-list branch adopts the other branch's type.
[ "def listOrEmpty (xs : List Nat) : List Nat := (if List.isEmpty xs then [] else xs)" ]
[ ":: list-or-empty ( xs -- ys ) xs empty? [ { } ] [ xs ] if ;"
  { { "xs" "List Nat" } { "ys" "List Nat" } }
  { "kernel" "locals" "sequences" } factor>lean-defs ]
unit-test

! assoc-filter with a Prop-valued predicate quotation wraps it
! in decide (regression: the wrapping used to be lost).
[ "def keepPos (table : List ((List Nat) × Rat)) : List ((List Nat) × Rat) := assocFilter (fun k v => decide ((v > 0))) table" ]
[ ": keep-pos ( table -- table' ) [ nip 0 > ] assoc-filter ;"
  { { "table" "Assoc String Rat" } }
  { "assocs" "kernel" "math" "math.order" } factor>lean-defs ]
unit-test

! The head pattern variable is _ when the body does not use it,
! and an integer literal adopts Nat instead of promoting to Rat.
[ "def myLength (xs : List Nat) : Nat :=\n  match xs with\n  | [] => 0\n  | _ :: xs' => (myLength xs' + 1)" ]
[ ":: my-length ( xs -- n ) xs empty? [ 0 ] [ xs rest my-length 1 + ] if ;"
  { { "xs" "List Nat" } { "n" "Nat" } }
  { "kernel" "locals" "sequences" "math" } factor>lean-defs ]
unit-test

! ---------- Stage 7c: immutable tuples ----------
! A real tuple in this vocabulary, for the L2 rendering tests.
TUPLE: test-point { x integer } { y integer } ;

[ "⟨3, 4⟩" ] [ 3 4 test-point boa (value>string) ] unit-test

[ "[⟨1, 2⟩, ⟨3, 4⟩]" ]
[ 1 2 test-point boa 3 4 test-point boa 2array (value>string) ]
unit-test

[ "⟨⟨1, 2⟩, ⟨3, 4⟩⟩" ]
[ "{ a := { x := 1, y := 2 }, b := { x := 3, y := 4 } }"
  (normalize-lean) ] unit-test

[ "[⟨1, 2⟩, ⟨3, 4⟩]" ]
[ "[{ x := 1, y := 2 }, { x := 3, y := 4 }]" (normalize-lean) ]
unit-test

[ "[⟨1, 2⟩, 3]" ]
[ "({ x := 1, y := 2 }, 3)" (normalize-lean) ] unit-test

[ "⟨1, 2⟩" ] [ "some { x := 1, y := 2 }" (normalize-lean) ] unit-test

[ "[⟨\"a, b\", 1⟩, ⟨\"c\", 2⟩]" ]
[ "[(\"a, b\", 1), (\"c\", 2)]" (normalize-lean) ] unit-test

[ V{ "TUPLE: point { x integer } ;" "C: <point> point"
     ": get-x ( p -- x ) x>> ;" } ]
[ "TUPLE: point { x integer } ;\nC: <point> point\n: get-x ( p -- x ) x>> ;"
  (split-definitions) ] unit-test

! Construction and projection; the tuple name is usable as a
! type in the environment, and an environment entry agreeing
! with the annotation is accepted.
[ "structure Point where\n  x : Int\n  y : Int\nderiving Repr, DecidableEq, BEq\n\ndef makePoint (x : Int) (y : Int) : Point := ⟨ x, y ⟩\n\ndef getX (p : Point) : Int := Point.x p" ]
[ "TUPLE: point { x integer } { y integer } ;\n: make-point ( x y -- p ) point boa ;\n: get-x ( p -- x ) x>> ;"
  { { "x" "Int" } { "y" "Int" } { "p" "point" } { "point.x" "Int" } }
  { "kernel" "accessors" } factor>lean-defs ] unit-test

! Nested tuples, declared in dependency-reverse order: the
! structures come out in dependency order regardless.
[ "structure Point where\n  x : Int\n  y : Int\nderiving Repr, DecidableEq, BEq\n\nstructure Seg where\n  a : Point\n  b : Point\nderiving Repr, DecidableEq, BEq\n\ndef segX (s : Seg) : Int := Point.x (Seg.a s)\n\ndef makeSeg (p : Point) (q : Point) : Seg := ⟨ p, q ⟩\n\ndef originSeg : Seg := ⟨ ⟨ 0, 0 ⟩, ⟨ 0, 0 ⟩ ⟩" ]
[ "TUPLE: seg { a point } { b point } ;\nTUPLE: point { x integer } { y integer } ;\n:: seg-x ( s -- x ) s a>> x>> ;\n:: make-seg ( p q -- s ) p q seg boa ;\n: origin-seg ( -- s ) seg new ;"
  { { "s" "seg" } { "x" "Int" } { "p" "point" } { "q" "point" } }
  { "kernel" "accessors" "locals" } factor>lean-defs ] unit-test

! Predicates fold on the operand type; an Option operand gives
! Option.isSome (the f-or-tuple model).
[ "structure Point where\n  x : Int\n  y : Int\nderiving Repr, DecidableEq, BEq\n\ndef isPoint (p : Point) : Bool := true\n\ndef isNum (n : Rat) : Bool := false\n\ndef hasPoint (op : Option Point) : Bool := Option.isSome op" ]
[ "TUPLE: point { x integer } { y integer } ;\n: is-point ( p -- flag ) point? ;\n: is-num ( n -- flag ) point? ;\n: has-point ( op -- flag ) point? ;"
  { { "p" "point" } { "flag" "Bool" } { "n" "Rat" }
    { "op" "Option point" } }
  { "kernel" "accessors" } factor>lean-defs ] unit-test

! C: is the <name> constructor (all slots, like boa); new uses
! the measured typed-slot defaults and initial: values.
[ "structure Point where\n  x : Int\n  y : Int\n  label : List Nat\nderiving Repr, DecidableEq, BEq\n\ndef origin : Point := ⟨ 0, 7, (str \"\") ⟩\n\ndef mk (x : Int) (y : Int) (label : List Nat) : Point := ⟨ x, y, label ⟩" ]
[ "TUPLE: point { x integer } { y integer initial: 7 } { label string } ;\nC: <point> point\n: origin ( -- p ) point new ;\n: mk ( x y label -- p ) <point> ;"
  { { "p" "point" } { "x" "Int" } { "y" "Int" } { "label" "String" } }
  { "kernel" "accessors" } factor>lean-defs ] unit-test

[ "structure Cfg where\n  name : List Nat\n  on : Bool\n  items : List Rat\nderiving Repr, DecidableEq, BEq\n\ndef defaultCfg : Cfg := ⟨ (str \"hi\"), true, [] ⟩" ]
[ "TUPLE: cfg { name string initial: \"hi\" } { on boolean initial: t } { items array initial: { } } ;\n: default-cfg ( -- c ) cfg new ;"
  { { "c" "cfg" } { "cfg.items" "List Rat" } }
  { "kernel" "accessors" } factor>lean-defs ] unit-test

! array/sequence annotations are completed by the environment;
! object is completed the same way.
[ "structure Bag where\n  items : List Rat\nderiving Repr, DecidableEq, BEq\n\ndef getItems (b : Bag) : List Rat := Bag.items b\n\ndef makeBag (items : List Rat) : Bag := ⟨ items ⟩" ]
[ "TUPLE: bag { items array } ;\n: get-items ( b -- items ) items>> ;\n: make-bag ( items -- b ) bag boa ;"
  { { "b" "bag" } { "items" "List Rat" } { "bag.items" "List Rat" } }
  { "kernel" "accessors" } factor>lean-defs ] unit-test

[ "structure Holder where\n  body : List Nat\nderiving Repr, DecidableEq, BEq\n\ndef getBody (h : Holder) : List Nat := Holder.body h\n\ndef emptyHolder : Holder := ⟨ (str \"\") ⟩" ]
[ "TUPLE: holder { body sequence } ;\n: get-body ( h -- body ) body>> ;\n: empty-holder ( -- h ) holder new ;"
  { { "h" "holder" } { "body" "String" } { "holder.body" "String" } }
  { "kernel" "accessors" } factor>lean-defs ] unit-test

[ "structure Box where\n  value : Rat\nderiving Repr, DecidableEq, BEq\n\ndef getValue (b : Box) : Rat := Box.value b" ]
[ "TUPLE: box { value object } ;\n: get-value ( b -- value ) value>> ;"
  { { "b" "box" } { "value" "Rat" } { "box.value" "Rat" } }
  { "kernel" "accessors" } factor>lean-defs ] unit-test

! Untyped slots take their type from "tuple.slot" environment
! entries, which disambiguate a slot name shared by two tuples;
! readers dispatch on the operand type.
[ "structure Point where\n  x : Int\nderiving Repr, DecidableEq, BEq\n\nstructure Label where\n  x : List Nat\nderiving Repr, DecidableEq, BEq\n\ndef pointX (p : Point) : Int := Point.x p\n\ndef labelX (l : Label) : List Nat := Label.x l" ]
[ "TUPLE: point x ;\nTUPLE: label x ;\n: point-x ( p -- x ) x>> ;\n: label-x ( l -- s ) x>> ;"
  { { "p" "point" } { "x" "Int" } { "l" "label" } { "s" "String" }
    { "point.x" "Int" } { "label.x" "String" } }
  { "kernel" "accessors" } factor>lean-defs ] unit-test

! An Option slot models f-or-value: boa wraps, f becomes none.
[ "structure Point where\n  x : Int\n  y : Int\nderiving Repr, DecidableEq, BEq\n\nstructure Holder where\n  maybe : Option Point\nderiving Repr, DecidableEq, BEq\n\ndef wrap (p : Point) : Holder := ⟨ some p ⟩\n\ndef emptyHolder : Holder := ⟨ none ⟩" ]
[ "TUPLE: point { x integer } { y integer } ;\nTUPLE: holder maybe ;\n: wrap ( p -- h ) holder boa ;\n: empty-holder ( -- h ) f holder boa ;"
  { { "h" "holder" } { "p" "point" }
    { "holder.maybe" "Option point" } }
  { "kernel" "accessors" } factor>lean-defs ] unit-test

! Tuples in lists: map with a reader, member? (BEq), equality
! filter (DecidableEq), sort-by a reader key.
[ "structure Point where\n  x : Int\n  y : Int\nderiving Repr, DecidableEq, BEq\n\ndef xsOf (ps : List Point) : List Int := List.map (fun x => Point.x x) ps\n\ndef hasOrigin (ps : List Point) : Bool := List.contains ps (⟨ 0, 0 ⟩)" ]
[ "TUPLE: point { x integer } { y integer } ;\n: xs-of ( ps -- xs ) [ x>> ] map ;\n:: has-origin ( ps -- flag ) 0 0 point boa ps member? ;"
  { { "ps" "List point" } { "xs" "List Int" } { "flag" "Bool" } }
  { "kernel" "accessors" "sequences" "locals" } factor>lean-defs ]
unit-test

[ "structure Point where\n  x : Int\n  y : Int\nderiving Repr, DecidableEq, BEq\n\ndef origins (ps : List Point) : List Point := List.filter (fun x => decide ((x = ⟨ 0, 0 ⟩))) ps\n\ndef byX (ps : List Point) : List Point := List.mergeSort ps (fun a1 b2 => (fun a b => decide ((a ≤ b))) ((fun x => Point.x x) a1) ((fun x => Point.x x) b2))" ]
[ "TUPLE: point { x integer } { y integer } ;\n: origins ( ps -- qs ) [ 0 0 point boa = ] filter ;\n: by-x ( ps -- qs ) [ x>> ] sort-by ;"
  { { "ps" "List point" } { "qs" "List point" } }
  { "kernel" "accessors" "sequences" "sorting" } factor>lean-defs ]
unit-test

! A tuple as an assoc key (BEq), and self-reference through List.
[ "structure Point where\n  x : Int\n  y : Int\nderiving Repr, DecidableEq, BEq\n\ndef lookupPoint (key : Point) (table : List (Point × Rat)) : Option Rat := assocAt key table" ]
[ "TUPLE: point { x integer } { y integer } ;\n: lookup-point ( key table -- ov ) at ;"
  { { "key" "point" } { "table" "Assoc point Rat" }
    { "ov" "Option Rat" } }
  { "kernel" "accessors" "assocs" } factor>lean-defs ] unit-test

[ "structure Tree where\n  value : Int\n  kids : List Tree\nderiving Repr, BEq\n\ndef kidsOf (t : Tree) : List Tree := Tree.kids t" ]
[ "TUPLE: tree { value integer } kids ;\n: kids-of ( t -- kids ) kids>> ;"
  { { "t" "tree" } { "kids" "List tree" } { "tree.kids" "List tree" } }
  { "kernel" "accessors" } factor>lean-defs ] unit-test

! Zero-slot tuple, a Lean-keyword slot name, read-only slots,
! and a function-typed field (no deriving line).
[ "structure Marker where\nderiving Repr, DecidableEq, BEq\n\ndef makeMarker : Marker := ⟨⟩" ]
[ "TUPLE: marker ;\n: make-marker ( -- m ) marker boa ;"
  { { "m" "marker" } } { "kernel" "accessors" } factor>lean-defs ]
unit-test

[ "structure Kw where\n  «match» : Int\nderiving Repr, DecidableEq, BEq\n\ndef getMatch (k : Kw) : Int := Kw.«match» k" ]
[ "TUPLE: kw { match integer read-only } ;\n: get-match ( k -- x ) match>> ;"
  { { "k" "kw" } { "x" "Int" } }
  { "kernel" "accessors" } factor>lean-defs ] unit-test

[ "structure FnHolder where\n  gSlot : Nat → Nat\n\ndef makeHolder (g : Nat → Nat) : FnHolder := ⟨ g ⟩" ]
[ "TUPLE: fn-holder g-slot ;\n:: make-holder ( g -- h ) g fn-holder boa ;"
  { { "g" "Nat → Nat" } { "h" "fn-holder" }
    { "fn-holder.g-slot" "Nat → Nat" } }
  { "kernel" "accessors" "locals" } factor>lean-defs ] unit-test

! Unsupported tuple shapes are reported, not translated:
! setter, inheritance, untyped slot without an environment
! entry, annotation/environment conflict, float slot, object
! slot without an environment type, array without an element
! type, new with an f-default slot of non-Option type, boa
! narrowing, reader on the wrong type, computed boa class,
! duplicate and mutually recursive tuples, direct
! self-reference, C: for an undeclared tuple.
[ "TUPLE: point { x integer } { y integer } ;\n: set-x ( p x -- p' ) >>x ;"
  { { "p" "point" } { "x" "Int" } }
  { "kernel" "accessors" } factor>lean-defs ] must-fail

[ "TUPLE: point { x integer } ;\nTUPLE: sub < point extra ;"
  { } { "kernel" } factor>lean-defs ] must-fail

[ "TUPLE: point x y ;\n: get-x ( p -- x ) x>> ;"
  { { "p" "point" } { "x" "Int" } }
  { "kernel" "accessors" } factor>lean-defs ] must-fail

[ "TUPLE: point { x integer } ;\n: get-x ( p -- x ) x>> ;"
  { { "p" "point" } { "x" "Rat" } { "point.x" "Rat" } }
  { "kernel" "accessors" } factor>lean-defs ] must-fail

[ "TUPLE: m { v float } ;\n: get-v ( m -- v ) v>> ;"
  { { "m" "m" } { "v" "Rat" } }
  { "kernel" "accessors" } factor>lean-defs ] must-fail

[ "TUPLE: box { value object } ;\n: get-value ( b -- value ) value>> ;"
  { { "b" "box" } { "value" "Rat" } }
  { "kernel" "accessors" } factor>lean-defs ] must-fail

[ "TUPLE: bag { items array } ;\n: get-items ( b -- items ) items>> ;"
  { { "b" "bag" } { "items" "List Rat" } }
  { "kernel" "accessors" } factor>lean-defs ] must-fail

[ "TUPLE: point { x integer } label ;\n: origin ( -- p ) point new ;"
  { { "p" "point" } { "point.label" "String" } }
  { "kernel" "accessors" } factor>lean-defs ] must-fail

[ "TUPLE: point { x integer } { y integer } ;\n:: bad ( r -- p ) r 0 point boa ;"
  { { "r" "Rat" } { "p" "point" } }
  { "kernel" "accessors" "locals" } factor>lean-defs ] must-fail

[ "TUPLE: point { x integer } ;\n: bad ( n -- x ) x>> ;"
  { { "n" "Rat" } { "x" "Int" } }
  { "kernel" "accessors" } factor>lean-defs ] must-fail

[ "TUPLE: point { x integer } { y integer } ;\n: bad ( x y -- p ) dup boa ;"
  { { "x" "Int" } { "y" "Int" } { "p" "point" } }
  { "kernel" "accessors" } factor>lean-defs ] must-fail

[ "TUPLE: point { x integer } ;\nTUPLE: point { y integer } ;"
  { } { "kernel" } factor>lean-defs ] must-fail

[ "TUPLE: a { x b } ;\nTUPLE: b { y a } ;"
  { } { "kernel" } factor>lean-defs ] must-fail

[ "TUPLE: node { next node } ;"
  { } { "kernel" } factor>lean-defs ] must-fail

[ "C: <point> point\n: mk ( x -- p ) <point> ;"
  { { "x" "Int" } { "p" "point" } }
  { "kernel" "accessors" } factor>lean-defs ] must-fail

[ "TUPLE: point { x-y integer } { xY integer } ;"
  { } { "kernel" } factor>lean-defs ] must-fail

[ "TUPLE: point-a { x integer } ;\nTUPLE: point--a { x integer } ;"
  { } { "kernel" } factor>lean-defs ] must-fail

! ---------- Stage 7d: strings (List Nat model) ----------
! Literals render through the prelude str helper; the pseudo-type
! String renders as List Nat everywhere it occurs.
[ "def greeting : List Nat := (str \"héllo\")" ]
[ ": greeting ( -- s ) \"héllo\" ;"
  { { "s" "String" } } { "kernel" } factor>lean-defs ]
unit-test

[ "def q : List Nat := (str \"a\\\"b\\\\c\\nd\\te\")" ]
[ ": q ( -- s ) \"a\\\"b\\\\c\\nd\\te\" ;"
  { { "s" "String" } } { "kernel" } factor>lean-defs ]
unit-test

[ "def slen (s : List Nat) : Nat := List.length s" ]
[ ": slen ( s -- n ) length ;"
  { { "s" "String" } { "n" "Nat" } } { "sequences" }
  factor>lean-defs ]
unit-test

[ "def cat (s : List Nat) (t : List Nat) : List Nat := (s ++ t)" ]
[ ": cat ( s t -- u ) append ;"
  { { "s" "String" } { "t" "String" } { "u" "String" } }
  { "sequences" } factor>lean-defs ]
unit-test

! append's result class follows the first operand (measured).
[ "def cat2 (s : List Nat) (xs : List Nat) : List Nat := (s ++ xs)" ]
[ ": cat2 ( s xs -- u ) append ;"
  { { "s" "String" } { "xs" "List Nat" } { "u" "String" } }
  { "sequences" } factor>lean-defs ]
unit-test

[ "def rev (s : List Nat) : List Nat := List.reverse s" ]
[ ": rev ( s -- t ) reverse ;"
  { { "s" "String" } { "t" "String" } } { "sequences" }
  factor>lean-defs ]
unit-test

[ "def headCh (s : List Nat) : Nat := List.head! s" ]
[ ": head-ch ( s -- c ) first ;"
  { { "s" "String" } { "c" "Nat" } } { "sequences" }
  factor>lean-defs ]
unit-test

[ "def chAt (s : List Nat) : Nat := List.getD s 2 0" ]
[ ": ch-at ( s -- c ) 2 swap nth ;"
  { { "s" "String" } { "c" "Nat" } } { "kernel" "sequences" }
  factor>lean-defs ]
unit-test

! map/filter over a string stay String (measured result class).
[ "def bump (s : List Nat) : List Nat := List.map (fun x => (x + 1)) s" ]
[ ": bump ( s -- t ) [ 1 + ] map ;"
  { { "s" "String" } { "t" "String" } } { "sequences" "math" }
  factor>lean-defs ]
unit-test

[ "def keepA (s : List Nat) : List Nat := List.filter (fun x => decide ((x = 97))) s" ]
[ ": keep-a ( s -- t ) [ CHAR: a = ] filter ;"
  { { "s" "String" } { "t" "String" } } { "sequences" "math" }
  factor>lean-defs ]
unit-test

! cons/sort/take-while on a string give List Nat, not String
! (Factor returns a cons-state / array / slice there, measured).
[ "def prepend (c : Nat) (s : List Nat) : List Nat := (c :: s)" ]
[ ": prepend ( c s -- xs ) cons ;"
  { { "c" "Nat" } { "s" "String" } { "xs" "List Nat" } }
  { "lists" "sequences" } factor>lean-defs ]
unit-test

[ "def sortedChars (s : List Nat) : List Nat := List.mergeSort s (fun a b => decide ((a ≤ b)))" ]
[ ": sorted-chars ( s -- xs ) sort ;"
  { { "s" "String" } { "xs" "List Nat" } } { "sorting" }
  factor>lean-defs ]
unit-test

[ "def aPrefix (s : List Nat) : List Nat := List.takeWhile (fun x => decide ((x = 97))) s" ]
[ ": a-prefix ( s -- xs ) [ CHAR: a = ] take-while ;"
  { { "s" "String" } { "xs" "List Nat" } }
  { "sequences" "sequences.extras" "math" } factor>lean-defs ]
unit-test

! Sorting strings uses the lexLe dictionary order.
[ "def sortedWords (ss : List (List Nat)) : List (List Nat) := List.mergeSort ss (lexLe (fun a b => decide ((a ≤ b))))" ]
[ ": sorted-words ( ss -- ts ) sort ;"
  { { "ss" "List String" } { "ts" "List String" } } { "sorting" }
  factor>lean-defs ]
unit-test

[ "def fields (s : List Nat) : List (List Nat) := splitOn (str \",\") s" ]
[ ": fields ( s -- pieces ) \",\" split ;"
  { { "s" "String" } { "pieces" "List String" } } { "splitting" }
  factor>lean-defs ]
unit-test

[ "def unfields (pieces : List (List Nat)) : List Nat := joinWith (str \",\") pieces" ]
[ ": unfields ( pieces -- s ) \",\" join ;"
  { { "pieces" "List String" } { "s" "String" } } { "splitting" }
  factor>lean-defs ]
unit-test

[ "def middle (s : List Nat) : List Nat := List.take ((3 - 1)) (List.drop 1 s)" ]
[ ": middle ( s -- t ) 1 3 rot subseq ;"
  { { "s" "String" } { "t" "String" } } { "kernel" "sequences" }
  factor>lean-defs ]
unit-test

[ "def shout (s : List Nat) : List Nat := upperAscii s" ]
[ ": shout ( s -- t ) >upper ;"
  { { "s" "String" } { "t" "String" } } { "ascii" }
  factor>lean-defs ]
unit-test

[ "def whisper (s : List Nat) : List Nat := lowerAscii s" ]
[ ": whisper ( s -- t ) >lower ;"
  { { "s" "String" } { "t" "String" } } { "ascii" }
  factor>lean-defs ]
unit-test

[ "def upCh (c : Nat) : Nat := upperChar c" ]
[ ": up-ch ( c -- d ) ch>upper ;"
  { { "c" "Nat" } { "d" "Nat" } } { "ascii" } factor>lean-defs ]
unit-test

[ "def fmt (x : Rat) : List Nat := ratToStr x" ]
[ ": fmt ( x -- s ) number>string ;"
  { { "x" "Rat" } { "s" "String" } } { "math.parser" }
  factor>lean-defs ]
unit-test

[ "def fmtI (m : Int) : List Nat := intToStr m" ]
[ ": fmt-i ( m -- s ) number>string ;"
  { { "m" "Int" } { "s" "String" } } { "math.parser" }
  factor>lean-defs ]
unit-test

[ "def parse (s : List Nat) : Option Rat := parseRat s" ]
[ ": parse ( s -- ov ) string>number ;"
  { { "s" "String" } { "ov" "Option Rat" } } { "math.parser" }
  factor>lean-defs ]
unit-test

! index gives Option Nat (Factor gives f on a miss).
[ "def findA (s : List Nat) : Option Nat := indexOpt 97 s" ]
[ ": find-a ( s -- ov ) CHAR: a swap index ;"
  { { "s" "String" } { "ov" "Option Nat" } }
  { "kernel" "sequences" } factor>lean-defs ]
unit-test

[ "def hasA (s : List Nat) : Bool := List.contains s 97" ]
[ ": has-a ( s -- flag ) CHAR: a swap member? ;"
  { { "s" "String" } { "flag" "Bool" } }
  { "kernel" "sequences" } factor>lean-defs ]
unit-test

! Equality on strings; a Prop result adopts a Bool output.
[ "def isHi (s : List Nat) : Bool := decide ((s = (str \"hi\")))" ]
[ ": is-hi ( s -- flag ) \"hi\" = ;"
  { { "s" "String" } { "flag" "Bool" } } { "kernel" "math" }
  factor>lean-defs ]
unit-test

! min on strings follows the dictionary order via lexLe.
[ "def smaller (s : List Nat) (t : List Nat) : List Nat := (if ((lexLe (fun a b => decide ((a ≤ b)))) s t = true) then s else t)" ]
[ ": smaller ( s t -- u ) min ;"
  { { "s" "String" } { "t" "String" } { "u" "String" } }
  { "math.order" } factor>lean-defs ]
unit-test

! CHAR: literals are integer literals (measured forms include
! \s, \n, \\, \" and unicode characters); character arithmetic
! is Nat arithmetic on code points.
[ "def codeA : Nat := 97" ]
[ ": code-a ( -- c ) CHAR: a ;"
  { { "c" "Nat" } } { "kernel" } factor>lean-defs ]
unit-test

[ "def nextCh (s : List Nat) : Nat := (List.head! s + 1)" ]
[ ": next-ch ( s -- c ) first 1 + ;"
  { { "s" "String" } { "c" "Nat" } } { "sequences" "math" }
  factor>lean-defs ]
unit-test

[ "def one (c : Nat) : List Nat := [ c ]" ]
[ ": one ( c -- s ) 1string ;"
  { { "c" "Nat" } { "s" "String" } } { "strings" }
  factor>lean-defs ]
unit-test

[ "def asString (xs : List Nat) : List Nat := xs" ]
[ ": as-string ( xs -- s ) >string ;"
  { { "xs" "List Nat" } { "s" "String" } } { "strings" }
  factor>lean-defs ]
unit-test

[ "def isStr (s : List Nat) : Bool := true" ]
[ ": is-str ( s -- flag ) string? ;"
  { { "s" "String" } { "flag" "Bool" } } { "strings" }
  factor>lean-defs ]
unit-test

! Structural recursion on a string argument.
[ "def revString (s : List Nat) : List Nat :=\n  match s with\n  | [] => (str \"\")\n  | sHead :: s' => (revString s' ++ [ sHead ])" ]
[ ":: rev-string ( s -- t ) s empty? [ \"\" ] [ s rest rev-string s first 1string append ] if ;"
  { { "s" "String" } { "t" "String" } }
  { "kernel" "locals" "sequences" "strings" } factor>lean-defs ]
unit-test

! A tuple string slot end to end, and an escaped initial: value.
[ "structure Label where\n  text : List Nat\nderiving Repr, DecidableEq, BEq\n\ndef getText (l : Label) : List Nat := Label.text l\n\ndef mkLabel (s : List Nat) : Label := ⟨ s ⟩" ]
[ "TUPLE: label { text string } ;\n: get-text ( l -- s ) text>> ;\n: mk-label ( s -- l ) label boa ;"
  { { "l" "label" } { "s" "String" } }
  { "kernel" "accessors" } factor>lean-defs ]
unit-test

[ "structure Cfg where\n  name : List Nat\nderiving Repr, DecidableEq, BEq\n\ndef defaultCfg : Cfg := ⟨ (str \"a\\nb\") ⟩" ]
[ "TUPLE: cfg { name string initial: \"a\\nb\" } ;\n: default-cfg ( -- c ) cfg new ;"
  { { "c" "cfg" } } { "kernel" "accessors" } factor>lean-defs ]
unit-test

[ "def prefix2 (s : List Nat) : List Nat := List.take 2 s" ]
[ ": prefix2 ( s -- t ) 2 head ;"
  { { "s" "String" } { "t" "String" } } { "sequences" }
  factor>lean-defs ]
unit-test

[ "def pairs (s : List Nat) : List (List Nat) := chunk 2 s" ]
[ ": pairs ( s -- pieces ) 2 group ;"
  { { "s" "String" } { "pieces" "List String" } } { "grouping" }
  factor>lean-defs ]
unit-test

[ "def flattenPieces (pieces : List (List Nat)) : List Nat := List.flatten pieces" ]
[ ": flatten-pieces ( pieces -- s ) concat ;"
  { { "pieces" "List String" } { "s" "String" } } { "sequences" }
  factor>lean-defs ]
unit-test

! L2 canonical rendering escapes strings like Lean's #eval.
[ "\"a\\\"b\\\\c\\nd\"" ] [ "a\"b\\c\nd" (value>string) ] unit-test

! Unsupported string shapes are reported, not translated:
! ordering comparisons (Factor errors on them), <=>, case
! conversion and string>number on non-strings, number>string
! on a string, and append of unrelated types.
[ ": bad-lt ( s t -- flag ) < ;"
  { { "s" "String" } { "t" "String" } { "flag" "Bool" } }
  { "math.order" } factor>lean-defs ] must-fail

[ ": bad-spaceship ( s t -- o ) <=> ;"
  { { "s" "String" } { "t" "String" } { "o" "Rat" } }
  { "math.order" } factor>lean-defs ] must-fail

[ ": bad-upper ( x -- y ) >upper ;"
  { { "x" "Rat" } { "y" "Rat" } }
  { "ascii" } factor>lean-defs ] must-fail

[ ": bad-parse ( x -- ov ) string>number ;"
  { { "x" "Rat" } { "ov" "Option Rat" } }
  { "math.parser" } factor>lean-defs ] must-fail

[ ": bad-fmt ( s -- t ) number>string ;"
  { { "s" "String" } { "t" "String" } }
  { "math.parser" } factor>lean-defs ] must-fail

[ ": bad-append ( s xs -- u ) append ;"
  { { "s" "String" } { "xs" "List Rat" } { "u" "String" } }
  { "sequences" } factor>lean-defs ] must-fail

! ---------- Stage 6 Phase 1: in-file declarations ----------
! verify-factor-vocab reads the declarations registered by
! factor.lean.decl parsing words and runs L0/L1/L2 from the
! vocabulary name alone.  These tests invoke Lean; they skip
! (trivially pass) where no Lean executable is available.
:: (lean-executable) ( -- path/f )
    home ".elan/bin/lean" append-path dup file-exists?
    [ ] [ drop f ] if ;

:: (vocab-summary) ( vocab-name -- summary )
    (lean-executable) lean-command set
    vocab-name verify-factor-vocab :> report
    report "proved" of length
    report "unproved" of length
    report "passed" of length
    report "failed" of length
    report "errors" of length 5 narray ;

:: (guarded-summary-or) ( vocab-name fallback -- summary )
    (lean-executable) [ vocab-name (vocab-summary) ]
    [ fallback ] if ;

! The declaration-bearing demo vocabulary verifies alone:
! one law proved, two cases passed, no errors.
[ { 1 0 2 0 0 } ]
[ "factor.lean.demo" { 1 0 2 0 0 } (guarded-summary-or) ]
unit-test

! Music with declarations reproduces Stage 3/4: five laws
! proved, law_totalDur_up unproved, 8/8 cases.  (The errors
! count is 1: the unproved law's unsolved-goals line.)
[ { 5 1 8 0 1 } ]
[ "music" { 5 1 8 0 1 } (guarded-summary-or) ]
unit-test

! An out-of-subset word is reported by name, not mistranslated
! and not thrown past the caller.  No Lean invocation needed.
[ { { "set-nth" } 1 } ]
[ "factor.lean.demo-unsupported" verify-factor-vocab
  dup "unsupported" of swap "errors" of length 2array ]
unit-test

! Cross-vocabulary pull-in: the closure of demo-user is its
! dependency first, then itself; basis vocabularies and the
! bridge's own vocabularies are not followed.
[ { "factor.lean.demo-dep" "factor.lean.demo-user" } ]
[ "factor.lean.demo-user" (vocab-closure) ]
unit-test

! verify-factor-vocab on the user alone pulls the
! dependency's source, types, law and case in: both laws
! proved, both cases passed, no errors.
[ { 2 0 2 0 0 } ]
[ "factor.lean.demo-user" { 2 0 2 0 0 } (guarded-summary-or) ]
unit-test

! Direct quotation-slot call demo: the law proves and the
! differential case passes (the §3.5 slice regression).
[ { 1 0 1 0 0 } ]
[ "factor.lean.demo-apply-quot" { 1 0 1 0 0 } (guarded-summary-or) ]
unit-test

! Ordering-symbol demo: length-preservation law proved,
! twelve boundary cases passed (descending/inv-sort-with,
! stability on duplicate keys, empty/singleton, <=>
! less/equal/greater on numbers and strings, <=> +lt+ =).
[ { 1 0 12 0 0 } ]
[ "factor.lean.demo-sort" { 1 0 12 0 0 } (guarded-summary-or) ]
unit-test

! A type-environment conflict across the closure is
! reported, not silently resolved, and nothing translates.
! No Lean invocation needed: the merge fails first.
[ t ]
[ "factor.lean.demo-conflict" verify-factor-vocab
  dup "translation" of f =
  swap "errors" of first
  "conflicting Lean type for slot" head? and ]
unit-test

! An unsupported word's error is attributed to the
! vocabulary that defines it.
[ t ]
[ "factor.lean.demo-unsupported" verify-factor-vocab
  "errors" of first
  "(in vocabulary factor.lean.demo-unsupported)" subseq-of? ]
unit-test

! ---------- Stage 6 Phase 2: type-inference proposals ----------
! Proposals are a reading of usage only: declared types are
! ignored, structure types come out wrong (note -> List Rat)
! with evidence comments, and generated Lean is produced only
! from confirmed declarations.
:: (proposal-type) ( paths slot -- type )
    paths (propose-types-report-files) slot swap at "type" of ;

[ { "Rat" "List Rat" "List List Rat" } ]
[ { "music/music.factor" } "ratio" (proposal-type)
  { "music/music.factor" } "note" (proposal-type)
  { "music/music.factor" } "phrase" (proposal-type) 3array ]
unit-test

[ { "Rat" "List Rat" } ]
[ { "factor/lean/demo/demo.factor" } "x" (proposal-type)
  { "factor/lean/demo/demo.factor" } "xs" (proposal-type)
  2array ]
unit-test

! Paste-ready declaration text with evidence comments.
[ t ]
[ "factor.lean.demo" propose-types
  dup "LEAN-TYPES: {" subseq-of? swap
  "{ \"x\" \"Rat\" }" subseq-of? and ]
unit-test

! Ordering slots are proposed as Ordering from <=> usage.
[ "Ordering" ]
[ { "factor/lean/demo-sort/demo-sort.factor" } "o"
  (proposal-type) ]
unit-test

! Match rate against the known-good music+forms environment:
! 10 of 21 slots match exactly; the 11 misses are the
! structure-derived slots (Note/Phrase and lists of them),
! which usage alone cannot name. (The rest-touching words
! moved to music.forms.rest, taking their slots with them.)
:: (known-music-forms-env) ( -- env )
    H{
        { "ratio" "Rat" } { "dur" "Rat" } { "factor" "Rat" }
        { "base" "Rat" } { "note" "Note" } { "phrase" "Phrase" }
        { "voices" "List Phrase" } { "freq" "Rat" }
        { "freqs" "List Rat" } { "?" "Bool" }
        { "beats" "Rat" } { "delay" "Rat" } { "interval" "Rat" }
        { "step" "Rat" } { "k" "Nat" } { "n" "Nat" }
        { "ratio^k" "Rat" } { "refrain" "Phrase" }
        { "a" "Phrase" } { "b" "Phrase" } { "theme" "Phrase" }
        { "bass" "Phrase" } { "melody" "Phrase" }
        { "voice" "Phrase" } { "episodes" "List Phrase" }
        { "quots" "List (Phrase → Phrase)" }
    } ;

:: (proposal-match-count) ( -- matched total )
    { "music/music.factor" "music/forms/forms.factor" }
    (propose-types-report-files) :> report
    (known-music-forms-env) :> known
    0 :> matched!
    0 :> total!
    report "order" of [ :> name
        name known at* :> found :> expected
        found [
            total 1 + total!
            name report at "type" of expected =
            [ matched 1 + matched! ] when
        ] when
    ] each
    matched total ;

[ { 10 21 } ]
[ (proposal-match-count) 2array ]
unit-test

! Single-vocabulary propose-types on a vocabulary calling
! external words (music.forms.rest calling music pitch/seq/up):
! the external-word note is recorded, not crashed on, and
! the text is exactly the propose-types-files text over
! the same single file.
[ t ]
[ "music.forms.rest" propose-types
  dup { "music/forms/rest/rest.factor" } propose-types-files =
  swap "! note: unknown word pitch; stack effect only"
  subseq-of? and ]
unit-test

! Same regression on the small fixture, which also has a
! word with no slots: proposal text with the pitch note.
[ t ]
[ "factor.lean.demo-propose" propose-types
  dup "LEAN-TYPES: {" subseq-of?
  swap "! note: unknown word pitch" subseq-of? and ]
unit-test

! ---------- Stage 6 Phase 3: verify-word (Route B) ----------
! The V:-defined demo word verifies from the word alone:
! its LAW: proves and its CASE: passes.  Lean-guarded like
! the Phase 1 tests.
:: (word-summary) ( word -- summary )
    (lean-executable) lean-command set
    word verify-word :> report
    report "proved" of length
    report "unproved" of length
    report "passed" of length
    report "failed" of length
    report "errors" of length 5 narray ;

:: (guarded-word-summary-or) ( word fallback -- summary )
    (lean-executable) [ word (word-summary) ]
    [ fallback ] if ;

[ { 1 0 1 0 0 } ]
[ "factor.lean.demo-word" require
  "quadruple" "factor.lean.demo-word" lookup-word
  { 1 0 1 0 0 } (guarded-word-summary-or) ]
unit-test

! The V::-defined demo word (locals form) verifies the
! same way: its LAW: proves and its CASE: passes.
[ { 1 0 1 0 0 } ]
[ "factor.lean.demo-word" require
  "octuple" "factor.lean.demo-word" lookup-word
  { 1 0 1 0 0 } (guarded-word-summary-or) ]
unit-test

! The definition splitter recognises V:: lines, so
! whole-vocabulary translation includes V:: words.
[ t ]
[ "V:: scaled ( x k -- y ) x k * ;"
  { { "x" "Rat" } { "k" "Rat" } { "y" "Rat" } }
  { "math" } factor>lean-defs
  "def scaled" subseq-of? ]
unit-test

! A word not defined with V: is reported, not verified.
[ "factor.lean.demo-word" require
  "double" "factor.lean.demo-word" lookup-word verify-word ]
must-fail

! ---------- Re-entrancy guard ----------
! Verification reloads the vocabulary's files, executing
! top-level code, so a file calling verify-word /
! verify-factor-vocab on itself at top level re-enters
! during the reload (as a script this recursed to retain
! stack overflow).  The guard returns a report marked
! "reentrant" for the inner call instead.  These tests
! simulate the nested call by seeding the in-progress set
! with the call's key, which is exactly the state the
! reload re-entry sees; no Lean invocation is needed
! because the re-entrant call is skipped before any work.

:: (seeded-reentrant-word) ( -- values )
    { { "word" "factor.lean.demo-word" "quadruple" } }
    (verify-in-progress) set-global
    "factor.lean.demo-word" require
    "quadruple" "factor.lean.demo-word" lookup-word
    verify-word :> report
    { } (verify-in-progress) set-global
    report "reentrant" of
    report "word" of
    report "errors" of length
    report "proved" of length 4array ;

[ { t "quadruple" 1 0 } ] [ (seeded-reentrant-word) ]
unit-test

:: (seeded-reentrant-vocab) ( -- values )
    { { "vocab" "factor.lean.demo-unsupported" } }
    (verify-in-progress) set-global
    "factor.lean.demo-unsupported" verify-factor-vocab
    :> report
    { } (verify-in-progress) set-global
    report "reentrant" of
    report "vocab" of
    report "errors" of length 3array ;

[ { t "factor.lean.demo-unsupported" 1 } ]
[ (seeded-reentrant-vocab) ]
unit-test

! The guard does not stick: after the seeded call, the
! same vocabulary verifies normally again (unsupported
! word reported, no reentrant mark).
[ { { "set-nth" } f } ]
[ "factor.lean.demo-unsupported" verify-factor-vocab
  dup "unsupported" of swap "reentrant" of 2array ]
unit-test
