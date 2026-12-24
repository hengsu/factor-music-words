USING: accessors arrays kernel locals math
       music.notation music.notation.metrical
       music.notation.model music.notation.pitches
       sequences sorting tools.test ;
IN: music.notation.metrical.tests

:: two-voice ( v1 v2 time -- score )
    v1 1array treble-staff v2 1array bass-staff
    2array <score> c4 >>tonic time >>time ;

:: kinds ( score -- kinds )
    score metrical-dissonances [ kind>> ] map sort >array ;

! Realignment is exact rational LCM.
{ 3 12 6 } [ 1 3/2 realign-period 3 4 realign-period
    2 3 realign-period ] unit-test
{ 0 1/2 } [ 0 displacement-index 3/2 displacement-index ]
unit-test

! 3 against 2: quarters against dotted quarters.
: three-two ( -- score )
    [ c5 q , d5 q , e5 q , f5 q , barline ,
      g5 q , a5 q , g5 q , f5 q , barline ,
      e5 q , d5 q , c5 q , d5 q , ] voice
    [ c4 q. , e4 q. , barline , g4 q. , e4 q. , barline ,
      c4 q. , e4 q. , g4 q. , ] voice
    { 4 4 } two-voice ;

{ { "grouping" } } [ three-two kinds ] unit-test
{ 3 } [ three-two metrical-dissonances first realign>> ]
unit-test

! Hemiola: half notes across 3/4 bars against the meter.
: hemiola ( -- score )
    [ c5 h , d5 q , barline , e5 h , d5 q , barline ,
      c5 h , d5 q , barline , e5 h , d5 q , ] voice
    [ c4 h , e4 h , barline , g4 h , e4 h , barline ,
      c4 h , e4 h , barline , g4 h , e4 h , ] voice
    { 3 4 } two-voice ;

{ t } [ hemiola kinds "grouping" swap member? ] unit-test

! Displacement: same half-note period, shifted a quarter.
: displaced ( -- score )
    [ c5 h , d5 h , barline , e5 h , d5 h , barline ,
      c5 h , d5 h , ] voice
    [ r q , c4 h , e4 q , barline , r q , g4 h , e4 q ,
      barline , r q , c4 h , e4 q , ] voice
    { 4 4 } two-voice ;

{ t } [ displaced kinds "displacement" swap member? ]
unit-test

! Plain meter: quarters and halves subdivide consonantly.
: plain ( -- score )
    [ c5 q , d5 q , e5 q , f5 q , barline ,
      g5 q , f5 q , e5 q , d5 q , ] voice
    [ c4 h , e4 h , barline , g4 h , e4 h , ] voice
    { 4 4 } two-voice ;

{ { } } [ plain kinds ] unit-test
{ "拍節的不協和なし" } [ plain metrical-summary ]
unit-test

! Varied rhythm forms no layer and reports nothing.
: varied ( -- score )
    [ c5 q , d5 e , e5 e , f5 h , barline ,
      g5 q. , f5 e , e5 h , ] voice
    [ c4 w , barline , g4 w , ] voice
    { 4 4 } two-voice ;

{ { } } [ varied kinds ] unit-test
{ "グルーピング型" "転位型" 2 }
[ "grouping" metrical-kind-ja
  "displacement" metrical-kind-ja
  metrical-kinds length ] unit-test
