! Orchestration demo: dovetail plan, chord distribution,
! attack/sustain split.
USING: accessors io kernel music.notation
       music.notation.model music.notation.orchestrate
       music.notation.pitches music.notation.sounding
       prettyprint sequences ;
IN: orchestrate-demo

: line ( -- voice )
    [ c6 q , d6 q , e6 q , d6 q , barline ,
      c6 h , b5 h , barline ,
      c3 q , d3 q , e3 q , d3 q , barline ,
      c3 h , b2 h , ] voice ;

"plan:" print
line { "violin" "cello" } dovetail-summary print
"sounding events per part (overlap bar included):" print
line { "violin" "cello" } dovetail-voice
[ >sounding length ] map .

"chord distribution (semis):" print
c3 e3 g3 3array { "cello" "viola" "violin" }
distribute-chord [ semi>> ] map .

"attack onsets / sustain onsets:" print
[ c5 q , d5 q , e5 q , f5 q , barline ,
  g5 h , f5 h , ] voice attack-sustain
[ >sounding [ first ] map . ] bi@
