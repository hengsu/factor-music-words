USING: accessors arrays combinators kernel make music.notation
       music.notation.model music.notation.pitches sequences
       tools.test ;
IN: music.notation.tests

! duration inheritance, scoped through a nested group:
! inner change to h does not leak to the outer g4
{ { 1/4 1/4 { 1/4 1/2 } 1/4 } }
[ [ c4 q , d4 tenuto , [ e4 , f4 h , ] cmn-raw triplet , g4 , ]
  cmn [ dup tuplet-group?
        [ events>> [ duration>> ] map ] [ duration>> ] if ] map ]
unit-test

! initial inherited duration is a quarter; dotted inherits too
{ { 3/8 3/8 } }
[ [ c4 q. , d4 , ] cmn [ duration>> ] map ] unit-test

! modifier order is free
{ 1/4 1/4 }
[ c4 q tenuto duration>> c4 tenuto q duration>> ] unit-test

! bare pitch becomes a note; rest inherits
{ { 1/2 1/2 } }
[ [ c4 h , r , ] cmn [ duration>> ] map ] unit-test

! chord heads keep per-head marks
{ 3 t }
[ [ c4 , e4 tie , g4 , ] cmn-raw chord
  [ heads>> length ]
  [ heads>> second marks>> "tie" has-mark? ] bi ]
unit-test

! voice folds barlines into bars; totals in whole-note units
{ { 2 1 } { 1/2 1/2 } }
[ [ [ c4 , e4 tie , g4 , ] cmn-raw chord q , e4 ,
    barline , e4 h , ] voice
  [ bars>> [ events>> length ] map ] [ voice-bar-totals ] bi ]
unit-test

! trailing barline makes no empty final bar
{ 1 }
[ [ c4 q , barline , ] voice bars>> length ] unit-test

! repeat-volta structure
{ 2 2 }
[ [ c4 q , d4 q , ] [ e4 h , ] [ f4 h , ] repeat-volta
  [ body>> length ] [ alternatives>> length ] bi ]
unit-test

! span validation through authoring marks
{ t }
[ [ c4 q mf slur-start , d4 e staccato cresc-start ,
    e4 e slur-end , f4 q forte , ] cmn spans-valid? ]
unit-test

{ f }
[ [ c4 q slur-start , d4 q , ] cmn spans-valid? ] unit-test

! score defaults
{ "major" "triadic" 440 { 4 4 } }
[ { } <score>
  { [ mode>> ] [ tuning-name>> ] [ reference>> ] [ time>> ] } cleave ]
unit-test

! spacer is a marked rest; duration inheritance applies
{ t 1/16 }
[ [ c4 s , spacer , ] cmn second
  [ spacer-event? ] [ duration>> ] bi ]
unit-test

! piano-staff groups staves; pickup sets the partial slot
{ "PianoStaff" 2 1/4 }
[ { } treble-staff { } bass-staff 2array piano-staff
  [ kind>> ] [ staves>> length ] bi
  { } <score> 1/4 pickup partial>> ]
unit-test

! ottava marks carry the level; spans must balance
{ 1 -1 2 t f }
[ [ c6 q ottava-up , ] cmn first marks>> first value>>
  [ c3 q ottava-down , ] cmn first marks>> first value>>
  [ c7 q 2 ottava-start , ] cmn first marks>> first value>>
  [ c6 q ottava-up , c5 ottava-end , ] cmn spans-valid?
  [ c6 q ottava-up , c5 , ] cmn spans-valid? ]
unit-test
