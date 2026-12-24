USING: accessors arrays continuations kernel locals math
       music.notation music.notation.model
       music.notation.orchestrate music.notation.pitches
       music.notation.sounding sequences tools.test ;
IN: music.notation.orchestrate.tests

! A line that starts in violin territory and ends below
! the violin's G3: the cello must take over.
: line ( -- voice )
    [ c6 q , d6 q , e6 q , d6 q , barline ,
      c6 h , b5 h , barline ,
      c3 q , d3 q , e3 q , d3 q , barline ,
      c3 h , b2 h , ] voice ;

{ { 0 0 1 1 } }
[ line { "violin" "cello" } dovetail-plan ] unit-test
{ "violin → violin → cello → cello" }
[ line { "violin" "cello" } dovetail-summary ] unit-test

! Realization: violin plays bars 1-2 plus the overlap
! bar 3 (4+2+4 sounding events), cello bars 3-4 (4+2).
{ { 10 6 } }
[ line { "violin" "cello" } dovetail-voice
  [ >sounding length ] map ] unit-test

! Continuity: a line both parts can play stays put.
{ { 0 0 } }
[ [ c5 q , d5 q , e5 q , f5 q , barline ,
    g5 h , f5 h , ] voice
  { "violin" "cello" } dovetail-plan ] unit-test

! A bar no part covers is f in the plan, rest everywhere.
{ { f } }
[ [ c1 w , ] voice { "violin" "cello" } dovetail-plan ]
unit-test
{ "—" }
[ [ c1 w , ] voice { "violin" "cello" } dovetail-summary ]
unit-test

! Range membership by sounding semi.
{ t f }
[ c6 "violin" instrument-range pitch-in-range?
  c3 "violin" instrument-range pitch-in-range? ] unit-test
{ 15 }
[ instrument-names length ] unit-test

! Chord distribution low to high; completeness check.
{ { -12 -8 -5 } }
[ c3 e3 g3 3array { "cello" "viola" "violin" }
  distribute-chord [ semi>> ] map ] unit-test
{ t }
[ c3 e3 g3 3array dup { "cello" "viola" "violin" }
  distribute-chord chord-complete? ] unit-test
{ f }
[ c3 e3 g3 c6 4array dup { "cello" "viola" }
  distribute-chord chord-complete? ] unit-test

! Attack layer takes each bar's first pitched event,
! sustain layer the rest.
{ { 0 4 } { 1 2 3 6 } }
[ [ c5 q , d5 q , e5 q , f5 q , barline ,
    g5 h , f5 h , ] voice attack-sustain
  [ >sounding [ first ] map ] bi@ ] unit-test

! Unknown instrument throws.
{ t }
[ [ "kazoo" instrument-range ] [ drop t ] recover ]
unit-test
