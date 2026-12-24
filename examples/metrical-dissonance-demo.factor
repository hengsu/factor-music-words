! Metrical dissonance demo: 3 against 2, hemiola,
! displacement. Prints findings for each score.
USING: accessors arrays formatting io kernel make prettyprint
       music.notation music.notation.metrical
       music.notation.model music.notation.pitches
       sequences ;
IN: metrical-dissonance-demo

:: report ( name score -- )
    name print
    score metrical-summary print
    score metrical-dissonances [
        dup kind>> print dup periods>> .
        realign>> "realign=%s\n" printf
    ] each ;

: three-two ( -- score )
    [ c5 q , d5 q , e5 q , f5 q , barline ,
      g5 q , a5 q , g5 q , f5 q , barline ,
      e5 q , d5 q , c5 q , d5 q , ] voice 1array treble-staff
    [ c4 q. , e4 q. , barline , g4 q. , e4 q. , barline ,
      c4 q. , e4 q. , g4 q. , ] voice 1array bass-staff
    2array piano-staff 1array <score>
    c4 >>tonic { 4 4 } >>time ;

: hemiola ( -- score )
    [ c5 h , d5 q , barline , e5 h , d5 q , barline ,
      c5 h , d5 q , barline , e5 h , d5 q , ] voice
    1array treble-staff
    [ c4 h , e4 h , barline , g4 h , e4 h , barline ,
      c4 h , e4 h , barline , g4 h , e4 h , ] voice
    1array bass-staff
    2array piano-staff 1array <score>
    c4 >>tonic { 3 4 } >>time ;

: displaced ( -- score )
    [ c5 h , d5 h , barline , e5 h , d5 h , barline ,
      c5 h , d5 h , ] voice 1array treble-staff
    [ r q , c4 h , e4 q , barline , r q , g4 h , e4 q ,
      barline , r q , c4 h , e4 q , ] voice 1array bass-staff
    2array piano-staff 1array <score>
    c4 >>tonic { 4 4 } >>time ;

"3 against 2" three-two report
"hemiola" hemiola report
"displacement" displaced report
