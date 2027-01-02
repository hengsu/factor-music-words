USING: arrays assocs eval factor.lean.decl kernel locals math
namespaces sequences sequences.generalizations tools.test vocabs
words ;
IN: factor.lean.decl.tests

: testcase-source ( -- string )
    "USING: factor.lean.decl kernel math sequences ;\n"
    "IN: factor.lean.decl.testcase\n"
    "LEAN-TYPES: { { \"x\" \"Rat\" } { \"y\" \"Rat\" } } ;\n"
    ": double ( x -- y ) dup + ;\n"
    ": positives ( xs -- ys ) [ 0 > ] filter ;\n"
    "LAWS: { H{ { \"name\" \"law_double\" }\n"
    "           { \"statement\" \"∀ (x : Rat), double x = x + x\" } } } ;\n"
    "CASES: { H{ { \"name\" \"pos\" } { \"laws\" { \"law_double\" \"law_missing\" } }\n"
    "            { \"lean\" \"positives [1, -2, 3, 0]\" }\n"
    "            { \"shape\" \"list\" }\n"
    "            { \"factor\" [ { 1 -2 3 0 } positives ] } } } ;\n"
    "LEAN-PRELUDE-FILE: \"prelude.lean\" ;\n"
    12 narray concat ;

: load-testcase ( -- )
    "factor.lean.decl.testcase" clear-lean-declarations
    testcase-source eval( -- ) ;

:: testcase-record ( -- record )
    "factor.lean.decl.testcase" lean-declaration-record ;

:: registered-values ( -- values )
    load-testcase
    testcase-record :> record
    record "types" of "x" of
    record "laws" of first "name" of
    record "cases" of first "name" of
    record "prelude-file" of 4array ;

:: reloaded-values ( -- values )
    load-testcase
    "USING: factor.lean.decl ; IN: factor.lean.decl.testcase\n"
    "LEAN-TYPES: { { \"x\" \"Int\" } } ;\n"
    "LAWS: { H{ { \"name\" \"law_double\" } { \"statement\" \"True\" } } } ;\n"
    3append eval( -- )
    testcase-record :> record
    record "laws" of length
    record "cases" of length
    record "types" of "x" of 3array ;

! Declarations register under the vocabulary being defined.
[ { "Rat" "law_double" "pos" "prelude.lean" } ]
[ registered-values ]
unit-test

! Reloading replaces laws/cases by name and merges types by slot,
! later entries winning; nothing duplicates.
[ { 1 1 "Int" } ]
[ reloaded-values ]
unit-test

! Malformed declarations fail at load time, naming the form.
[ "USING: factor.lean.decl ; IN: factor.lean.decl.testcase\n"
  "LEAN-TYPES: { { \"x\" 3 } } ;" append eval( -- ) ]
must-fail

[ "USING: factor.lean.decl ; IN: factor.lean.decl.testcase\n"
  "CASES: { H{ { \"name\" \"c\" } { \"lean\" \"1\" } { \"factor\" 3 } } } ;"
  append eval( -- ) ]
must-fail

[ "USING: factor.lean.decl ; IN: factor.lean.decl.testcase\n"
  "LAWS: { H{ { \"name\" \"l\" } } } ;" append eval( -- ) ]
must-fail


! Coverage maps laws to the cases tagged for them and reports
! unknown tags instead of ignoring them.
[ { 1 1 { } { "law_missing" } 1 } ]
[ load-testcase
  [let { "factor.lean.decl.testcase" } law-case-coverage :> report
    report "total" of report "covered" of
    report "uncovered" of report "unknown" of
    report "cases" of 5 narray ] ]
unit-test

[ "USING: factor.lean.decl ; IN: factor.lean.decl.testcase\n"
  "CASES: { H{ { \"name\" \"c\" } { \"lean\" \"1\" }"
  " { \"laws\" { 3 } } { \"factor\" [ 1 ] } } } ;"
  3append eval( -- ) ]
must-fail

! Clearing forgets the record.
[ f ]
[ load-testcase
  "factor.lean.decl.testcase" clear-lean-declarations
  testcase-record ]
unit-test

! ---------- Route B: V: / LAW: / CASE: ----------
:: (triple-word) ( -- word )
    "triple" "factor.lean.decl.testcase" lookup-word ;

:: (load-triple) ( -- )
    "USING: factor.lean.decl kernel math ;\n"
    "IN: factor.lean.decl.testcase\n"
    "V: triple ( x -- y ) dup dup + + ;\n"
    "LAW: H{ { \"name\" \"law_triple\" }\n"
    "        { \"statement\" \"∀ (x : Rat), triple x = x + x + x\" } } ;\n"
    "CASE: H{ { \"name\" \"triple-case\" } { \"lean\" \"triple 2\" }\n"
    "         { \"factor\" [ 2 triple ] } } ;\n"
    7 narray concat eval( -- ) ;

:: (triple-values) ( -- values )
    (load-triple)
    (triple-word) "lean-source" word-prop
    (triple-word) "lean-laws" word-prop length
    (triple-word) "lean-cases" word-prop length 3array ;

! V: captures the source (normalised to :) and LAW:/CASE:
! attach to the word.
[ { ": triple ( x -- y ) dup dup + + ;" 1 1 } ]
[ (triple-values) ]
unit-test

! Redefinition resets the attachments.
[ { 0 0 } ]
[ (load-triple)
  "USING: factor.lean.decl kernel math ;\n"
  "IN: factor.lean.decl.testcase\n"
  "V: triple ( x -- y ) 3 * ;\n" 3append eval( -- )
  (triple-word) "lean-laws" word-prop length
  (triple-word) "lean-cases" word-prop length 2array ]
unit-test

! LAW: after a plain definition is an error, not a silent
! attachment to the wrong word.
[ "USING: factor.lean.decl kernel math ;\n"
  "IN: factor.lean.decl.testcase\n"
  ": plain ( x -- y ) dup + ;\n"
  "LAW: H{ { \"name\" \"l\" } { \"statement\" \"True\" } } ;\n"
  4array concat eval( -- ) ]
must-fail

! Auto-verify is off by default.
[ f ] [ lean-auto-verify get ] unit-test

! Auto-verify opt-in: with lean-auto-verify true, the hook
! runs after a V: definition and its report is stored.
:: (auto-verify-values) ( -- values )
    [ drop H{ { "proved" { "stub" } } } ]
    lean-verify-hook set-global
    t lean-auto-verify set-global
    "USING: factor.lean.decl kernel math ;\n"
    "IN: factor.lean.decl.testcase\n"
    "V: triple ( x -- y ) 3 * ;\n" 3append eval( -- )
    f lean-auto-verify set-global
    f lean-verify-hook set-global
    (triple-word) "lean-report" word-prop "proved" of ;

[ { "stub" } ] [ (auto-verify-values) ] unit-test

! ---------- Route B: V:: (locals form) ----------
:: (scaled-word) ( -- word )
    "scaled" "factor.lean.decl.testcase" lookup-word ;

:: (load-scaled) ( -- )
    "USING: factor.lean.decl kernel locals math ;\n"
    "IN: factor.lean.decl.testcase\n"
    "V:: scaled ( x k -- y ) x k * ;\n"
    "LAW: H{ { \"name\" \"law_scaled\" }\n"
    "        { \"statement\" \"∀ (x k : Rat), scaled x k = x * k\" } } ;\n"
    "CASE: H{ { \"name\" \"scaled-case\" } { \"lean\" \"scaled 2 3\" }\n"
    "         { \"factor\" [ 2 3 scaled ] } } ;\n"
    7 narray concat eval( -- ) ;

:: (scaled-values) ( -- values )
    (load-scaled)
    (scaled-word) "lean-source" word-prop
    (scaled-word) "lean-laws" word-prop length
    (scaled-word) "lean-cases" word-prop length 3array ;

! V:: captures the source (normalised to ::) and LAW:/CASE:
! attach to the word.
[ { ":: scaled ( x k -- y ) x k * ;" 1 1 } ]
[ (scaled-values) ]
unit-test

! Redefinition with V:: resets the attachments.
[ { 0 0 } ]
[ (load-scaled)
  "USING: factor.lean.decl kernel locals math ;\n"
  "IN: factor.lean.decl.testcase\n"
  "V:: scaled ( x k -- y ) k x * ;\n" 3append eval( -- )
  (scaled-word) "lean-laws" word-prop length
  (scaled-word) "lean-cases" word-prop length 2array ]
unit-test
