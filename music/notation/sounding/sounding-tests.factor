USING: arrays kernel make music.notation music.notation.pitches
       music.notation.sounding sequences tools.test ;
IN: music.notation.sounding.tests

! tie merges, tenuto disappears (triadic D is 10/9)
{ { { 0 1 2 } { 2 10/9 3/4 } { 11/4 5/4 1 } } }
[ [ c4 q tie , c4 q , d4 e. tenuto , e4 q , ] cmn >sounding ]
unit-test

! untied repeats stay separate
{ { { 0 1 1 } { 1 1 1 } } }
[ [ c4 q , c4 q , ] cmn >sounding ] unit-test

! chord tie merges per head; voices merge sorted by onset
{ { { 0 1/2 2 } { 0 1 1 } { 0 5/4 2 } { 0 3/2 1 }
    { 2 3/4 2 } { 2 5/4 2 } } }
[ [ [ c4 , e4 tie , g4 , ] cmn-raw chord q , e4 ,
    barline , e4 h , ] voice
  [ c3 h , barline , g3 , ] voice 2array treble-staff
  >sounding ]
unit-test

! triplet scaling, grace excluded, tie across durations
{ { { 0 1 1/3 } { 1/3 10/9 1/3 } { 2/3 5/4 1/3 }
    { 1 5/4 3/2 } { 5/2 4/3 3/2 } } }
[ [ [ c4 e , d4 e , e4 e , ] cmn-raw triplet ,
    d4 e grace , e4 q tie , e4 e , f4 q. , ] cmn >sounding ]
unit-test

! repeat expansion with alternatives
{ { 1 10/9 5/4 1 10/9 4/3 } }
[ [ [ c4 q , d4 q , ] [ e4 h , ] [ f4 h , ] repeat-volta , ]
  cmn >sounding [ second ] map ]
unit-test

! rests advance the clock; >phrase drops onsets
{ { { 0 1 1 } { 2 10/9 2 } } }
[ [ c4 q , r q , d4 h , ] cmn >sounding ] unit-test

{ { { 1 1 } { 10/9 2 } } }
[ [ c4 q , r q , d4 h , ] cmn >phrase ] unit-test

! spacer advances the clock without an event; grace plus
! spacer leaves later onsets undrifted
{ { { 0 1 1 } { 9/4 5/4 2 } } }
[ [ c4 q , d4 s grace , spacer s , r q , e4 h , ] cmn
  >sounding ]
unit-test

! ottava does not change sounding: pitch is already sounding
{ { { 0 4 1 } { 1 2 1 } } }
[ [ c6 q ottava-up , c5 ottava-end , ] cmn >sounding ] unit-test

! repeat-twice plays the body twice (two empty alternatives,
! one per playing, matching the LilyPond volta count)
{ { { 0 1 1 } { 1 1 1 } } }
[ [ [ c4 q , ] repeat-twice , ] voice >sounding ] unit-test

! key change does not change sounding: ratios are already
! resolved, the signature is engraving state only
{ t }
[ [ a4 q , barline , a3 "major" key-change , cis5 q , ] voice
  >sounding
  [ a4 q , barline , cis5 q , ] voice >sounding = ]
unit-test
