USING: accessors arrays kernel make music.notation
       music.notation.lilypond music.notation.model
       music.notation.pitches quotations sequences splitting
       tools.test ;
IN: music.notation.lilypond.tests

{ "c'4~ c'4 d'8.-- e'4" }
[ [ c4 q tie , c4 q , d4 e. tenuto , e4 q , ] cmn >lilypond ]
unit-test

{ "\\new Staff { \\clef treble << { <c' e'~ g'>4 e'4 | e'2 } \\\\ { c2 | g2 } >> }" }
[ [ [ c4 , e4 tie , g4 , ] cmn-raw chord q , e4 ,
    barline , e4 h , ] voice
  [ c3 h , barline , g3 , ] voice 2array treble-staff
  >lilypond ]
unit-test

{ "\\tuplet 3/2 { c'8 d'8 e'8 } \\grace { d'8 } e'4~ e'8 f'4." }
[ [ [ c4 e , d4 e , e4 e , ] cmn-raw triplet ,
    d4 e grace , e4 q tie , e4 e , f4 q. , ] cmn >lilypond ]
unit-test

{ "c'4\\mf( d'8-.\\< e'8) f'4\\f-3" }
[ [ c4 q mf slur-start , d4 e staccato cresc-start ,
    e4 e slur-end , f4 q forte 3 fingering , ] cmn >lilypond ]
unit-test

{ "\\repeat volta 2 { c'4 d'4 } \\alternative { { e'2 } { f'2 } }" }
[ [ [ c4 q , d4 q , ] [ e4 h , ] [ f4 h , ] repeat-volta , ]
  cmn >lilypond ]
unit-test

! absolute Dutch names across octaves and alters
{ "fis' ees' bes cisis' geses' c, c'''''" }
[ { fis4 ees4 bes3 cisis4 geses4 c2 c8 }
  [ 1quotation call( -- p ) pitch>lilypond ] map " " join ]
unit-test

! forced and cautionary accidentals
{ "fis'!4 fis'?4" }
[ [ fis4 q forced-accidental , fis4 cautionary-accidental , ]
  cmn >lilypond ]
unit-test

! score header: key and time from the score tuple
{ "\\new Staff { \\clef treble \\key g \\major \\time 2/4 { d'2 } }" }
[ [ d4 h , ] voice 1array treble-staff 1array <score>
  g4 >>tonic { 2 4 } >>time >lilypond ]
unit-test

! grand staff grouping with pickup in each staff
{ "\\new PianoStaff << \\new Staff { \\clef treble \\key a \\minor \\time 2/4 \\partial 4 { b'4 | c''2 } } \\new Staff { \\clef bass \\key a \\minor \\time 2/4 \\partial 4 { r4 | a2 } } >>" }
[ [ b4 q , barline , c5 h , ] voice 1array treble-staff
  [ r q , barline , a3 h , ] voice 1array bass-staff
  2array piano-staff 1array <score>
  a3 >>tonic "minor" >>mode { 2 4 } >>time 1/4 pickup
  >lilypond ]
unit-test

! spacer rest prints as s and repays grace time
{ "c'4 \\grace { d'16 } s16 | e'2" }
[ [ c4 q , d4 s grace , spacer , barline , e4 h , ] voice
  >lilypond ]
unit-test

! ottava: prefix command, sounding pitch entered, end note outside
{ "c''4 \\ottava #1 c'''4 d'''4 \\ottava #0 c''4" }
[ [ c5 q , c6 ottava-up , d6 , c5 ottava-end , ] cmn >lilypond ]
unit-test

{ "\\ottava #-1 c4 d4 \\ottava #0 e4 \\ottava #2 c''''4 \\ottava #0 c''4" }
[ [ c3 q ottava-down , d3 , e3 ottava-end ,
    c7 2 ottava-start , c5 ottava-end , ] cmn >lilypond ]
unit-test

! ottava on chord, rest, and grace; nested start changes level
{ "\\ottava #1 <c''' e''' g'''>4 \\ottava #0 r4" }
[ [ [ c6 , e6 , g6 , ] cmn-raw chord q ottava-up ,
    r ottava-end , ] cmn >lilypond ]
unit-test

{ "\\ottava #1 \\grace { d'''8 } e'''4 \\ottava #0 c''4" }
[ [ d6 e grace ottava-up , e6 q , c5 ottava-end , ]
  cmn >lilypond ]
unit-test

{ "\\ottava #1 c'''4 \\ottava #2 c''''4 \\ottava #0 \\ottava #0 c''4" }
[ [ c6 q ottava-up , c7 2 ottava-start ,
    c5 ottava-end ottava-end , ] cmn >lilypond ]
unit-test

! plain repeat encoding: all-empty alternatives give the count
! (repeat-twice is two empty alternatives)
{ "\\repeat volta 2 { c'4 }" }
[ [ [ c4 q , ] repeat-twice , ] voice >lilypond ] unit-test

! key change at a bar boundary; diatonic notes need no
! accidental marks (LilyPond decides display from \\key)
{ "a'4 | \\key a \\major cis''4 fis''4 | \\key a \\minor c''4" }
[ [ a4 q , barline , a3 "major" key-change , cis5 q , fis5 ,
    barline , a3 "minor" key-change , c5 q , ] voice
  >lilypond ]
unit-test

! multi-voice staff prints the change once, in the first
! voice, even when both voices declare it; a change equal to
! the score header signature is suppressed
{ "\\new Staff { \\clef treble \\key a \\minor \\time 4/4 << { a'4 | \\key a \\major cis''4 } \\\\ { a2 | a2 } >> }" }
[ [ a4 q , barline , a3 "major" key-change , cis5 q , ] voice
  [ a3 h , barline , a3 "major" key-change , a3 h , ] voice
  2array treble-staff 1array <score>
  a3 >>tonic "minor" >>mode >lilypond ]
unit-test

{ "\\new Staff { \\clef treble \\key a \\minor \\time 4/4 { a'4 } }" }
[ [ a3 "minor" key-change , a4 q , ] voice 1array treble-staff
  1array <score> a3 >>tonic "minor" >>mode >lilypond ]
unit-test
