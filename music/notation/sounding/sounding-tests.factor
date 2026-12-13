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

! meter/clef changes do not change sounding
{ t }
[ [ c4 q , barline , 3 4 time-change , "bass" clef-change ,
    c3 q , ] voice >sounding
  [ c4 q , barline , c3 q , ] voice >sounding = ] unit-test

! D.C. al Fine: play through, jump back, stop after Fine
{ { { 0 1 1 } { 1 10/9 1 } { 2 5/4 1 } { 3 1 1 } } }
[ [ c4 q , fine , barline , d4 q , barline , e4 q ,
    dc-al-fine , ] voice >sounding ] unit-test

! D.S. al Fine: intro once, segno section twice to Fine
{ { 1 10/9 5/4 10/9 } }
[ [ c4 q , barline , segno , d4 q , fine , barline ,
    e4 q , ds-al-fine , ] voice >sounding
  [ second ] map ] unit-test

! D.C. al Coda: To Coda ignored first time, taken on
! the way back, then the coda section
{ { 1 10/9 1 5/4 } }
[ [ c4 q , to-coda , barline , d4 q , dc-al-coda ,
    barline , coda , e4 q , ] voice >sounding
  [ second ] map ] unit-test

! D.S. al Coda
{ { 1 10/9 5/4 10/9 4/3 } }
[ [ c4 q , barline , segno , d4 q , to-coda , barline ,
    e4 q , ds-al-coda , barline , coda , f4 q , ] voice
  >sounding [ second ] map ] unit-test

! signs without an instruction change nothing
{ t }
[ [ segno , c4 q , fine , barline , d4 q , ] voice
  >sounding
  [ c4 q , barline , d4 q , ] voice >sounding = ]
unit-test

! internal repeats are not re-taken on the jumped-back
! pass: volta plays body plus last ending, plain repeat
! its body once
{ { 1 10/9 1 5/4 4/3 1 5/4 } { 1 1 10/9 1 } }
[ [ [ c4 q , ] [ d4 q , ] [ e4 q , ] repeat-volta ,
    fine , barline , f4 q , dc-al-fine , ] voice
  >sounding [ second ] map
  [ [ c4 q , ] repeat-twice , fine , barline , d4 q ,
    dc-al-fine , ] voice >sounding [ second ] map ]
unit-test

! a repeat in the coda section is taken (not yet played)
{ { 1 10/9 1 5/4 5/4 } }
[ [ c4 q , to-coda , barline , d4 q , dc-al-coda ,
    barline , coda , [ e4 q , ] repeat-twice , ] voice
  >sounding [ second ] map ] unit-test

! the plan is score-wide: signs in one voice govern a
! voice without any (both jump back and stop at Fine)
{ { { 0 1/2 1 } { 0 1 1 } { 1 3/4 1 } { 1 10/9 1 }
    { 2 1 1 } { 2 5/4 1 } { 3 1/2 1 } { 3 1 1 } } }
[ [ c4 q , fine , barline , d4 q , barline , e4 q ,
    dc-al-fine , ] voice
  [ c3 q , barline , g3 q , barline , c4 q , ] voice
  2array treble-staff 1array <score> >sounding ]
unit-test

! a missing target cannot sound as written
[ [ c4 q , dc-al-fine , ] voice >sounding ] must-fail
[ [ c4 q , fine , barline , d4 q , ds-al-fine , ] voice
  >sounding ] must-fail
