USING: assocs eval factor.caps factor.caps.demo
factor.caps.demo.ceiling kernel locals music sequences
sequences.generalizations
tools.test ;
IN: factor.caps.tests

! Inferred caps propagate through call graph,
! including nested quotations (freqs -> freq-of
! inside curry/map, up -> transpose-note).
[ { { } { "type-error" } } ]
[ \ freqs inferred-caps
  dup "needs" of swap "fails" of 2array ] unit-test

[ { { } { } } ]
[ \ up inferred-caps
  dup "needs" of swap "fails" of 2array ] unit-test

! The deliberate under-declaration is caught, named,
! with the callee that requires the missing caps.
[ { "render" "under-declared" { "file" }
    { "io-error" "not-found" } { "load-score" } } ]
[ "factor.caps.demo" caps-violations first
  { "word" "kind" "missing-needs" "missing-fails"
    "via" } [ swap at ] with map ] unit-test

[ 1 ] [ "factor.caps.demo" caps-violations length ]
unit-test

! Correctly declared composites and the annotated
! music words pass.
[ { } ] [ "music" caps-violations ] unit-test

! Ceiling breach is caught even though fetch is
! honestly declared.
[ { "fetch" "over-ceiling" { "file" "io" } } ]
[ "factor.caps.demo.ceiling" caps-violations first
  { "word" "kind" "missing-needs" }
  [ swap at ] with map ] unit-test

! Unknown capability names are load-time errors.
[ "USING: factor.caps kernel ;\n"
  "IN: factor.caps.tests\n"
  ": probe ( -- ) ;\n"
  "CAPS: probe needs teleportation fails ;\n"
  4 narray concat eval( -- ) ] must-fail

! Annotating a nonexistent word is an error, and
! does not create the word.
[ "USING: factor.caps ;\n"
  "IN: factor.caps.tests\n"
  "CAPS: no-such-word-xyz needs file fails ;\n"
  3 narray concat eval( -- ) ] must-fail

! Programmatic annotation round-trips.
[ { { "clock" } { } } ]
[ \ retro { "clock" } { } annotate-caps
  \ retro inferred-caps
  dup "needs" of swap "fails" of 2array ] unit-test

[ f ] [ \ retro clear-caps \ retro word-caps ]
unit-test
