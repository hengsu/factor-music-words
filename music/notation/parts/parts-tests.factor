USING: accessors arrays kernel locals make music.notation
       music.notation.lilypond music.notation.model
       music.notation.parts music.notation.pitches
       music.notation.sounding sequences splitting strings
       tools.test ;
IN: music.notation.parts.tests

! A two-part score: flute with a three-bar rest, cello
! declaring the tempo and the D.S. al Fine.
:: two-part-score ( -- score )
    [ c4 q , d4 , e4 , f4 , barline ,
      r w , barline , r w , barline , r w , barline ,
      segno , g4 q , a4 , b4 , c5 , fine , ] voice
    1array treble-staff "Flute" named
    [ c3 q 1/4 72 metronome , d3 , e3 , f3 , barline ,
      c3 w , barline , c3 w , barline , c3 w , barline ,
      segno , g3 q , a3 , b3 , c4 , fine , barline ,
      d4 w , ds-al-fine , ] voice
    1array bass-staff "Cello" named 2array <score>
    "Suite" score-title "Composer" score-composer ;

! extraction keeps header, sets subtitle and compression,
! merges the other part's tempo and jump signs, and the
! rests compress to a counted multi-measure rest
{ "Suite" "Flute" t t t t }
[ two-part-score 0 extract-part
  { [ title>> ] [ subtitle>> ] [ compress-rests?>> ]
    [ >lilypond "R1*3" swap subseq? ]
    [ >lilypond "\\tempo 4 = 72" swap subseq? ]
    [ >lilypond "D.S. al Fine" swap subseq? ] } cleave ]
unit-test

! the extracted part sounds its voice plus the merged
! D.S. al Fine repeat, the written pass equal to the
! voice alone, and validates clean
{ 12 t t }
[ two-part-score 0 extract-part >sounding
  [ length ] [ 8 head ] bi
  two-part-score score-voices first >sounding =
  two-part-score 0 extract-part validate-score empty? ]
unit-test

! by name, and the names list
{ "Cello" { "Flute" "Cello" } }
[ two-part-score "Cello" extract-part/named subtitle>>
  two-part-score score-part-names ] unit-test

! unknown name and bad index throw
[ two-part-score "Oboe" extract-part/named ]
[ "no part named Oboe" = ] must-fail-with

[ two-part-score 5 extract-part ]
[ "part index out of range" = ] must-fail-with

! a meter change declared in another part breaks the
! rest run at its bar and prints in the part
:: meter-score ( -- score )
    [ r w , barline , r h. , barline , r h. , barline ,
      r h. , ] voice 1array treble-staff "Flute" named
    [ c3 w , barline , 3 4 time-change , c3 h. , barline ,
      c3 h. , barline , c3 h. , ] voice
    1array bass-staff 2array <score> ;

{ t t }
[ meter-score 0 extract-part
  [ >lilypond "R1 | \\time 3/4 R2.*3" swap subseq? ]
  [ validate-score empty? ] bi ]
unit-test

! a key change in the part itself breaks the run; a
! rehearsal text on a rest does too
{ t t }
[ [ r w , barline , g4 "major" key-change , r w , barline ,
    r w , barline , r w "B" text-above , barline ,
    r w , barline , r w , ] voice 1array treble-staff
  "Flute" named 1array <score> 0 extract-part >lilypond
  [ "R1 | \\key g \\major R1*2" swap subseq? ]
  [ "R1*2" swap subseq? ] bi ]
unit-test

! the pickup bar never compresses, later rests do
{ t }
[ [ r q , barline , r w , barline , r w , barline ,
    c4 w , ] voice 1array treble-staff "Flute" named
  1array <score> 1/4 pickup 0 extract-part >lilypond
  "\\partial 4 { r4 | R1*2 | c'1 }" swap subseq? ]
unit-test

! without compression the same rests print one per bar,
! and a single whole-bar rest in a part prints as R
{ t }
[ two-part-score >lilypond "r1 | r1 | r1" swap subseq?
  [ c4 w , barline , r w , barline , d4 w , ] voice
  1array treble-staff 1array <score> 0 extract-part
  >lilypond "| R1 |" swap subseq? and ]
unit-test

! hymn style: soprano and alto share a treble staff;
! extracting the alto keeps its lyrics, neutral stems,
! and the key change the soprano declared
:: hymn-score ( -- score )
    [ e4 q "La-" lyric , f4 "-men" lyric , g4 h ,
      barline , g4 "major" key-change , a4 w , ] voice
    stem-up
    [ c4 q "La-" lyric , d4 "-men" lyric , e4 h ,
      barline , fis4 w , ] voice stem-down 2array
    treble-staff "Choir" named 1array <score> ;

{ "Alto" f t t t }
[ hymn-score 0 1 "Alto" extract-voice-part
  { [ subtitle>> ]
    [ staves>> first voices>> first stem>> ]
    [ >lilypond "\\key g \\major" swap subseq? ]
    [ >lilypond "La -- men" swap subseq? ]
    [ validate-score empty? ] } cleave ]
unit-test

! the extracted alto sounds like the alto voice
{ t }
[ hymn-score dup 0 1 "Alto" extract-voice-part >sounding
  swap score-voices second >sounding = ] unit-test

! a transposing staff extracted from a named, transposing
! group inherits transposition and name, stays written
:: group-score ( -- score )
    [ d5 q , e5 , fis5 , g5 , ] voice 1array treble-staff
    [ d4 w , ] voice 1array treble-staff 2array
    "StaffGroup" swap make-staff-group
    b-flat-transposition transposing
    "Clarinets" named 1array <score> d4 >>tonic ;

{ "Clarinets" t t }
[ group-score 0 extract-staff-part
  [ subtitle>> ]
  [ staves>> first transposition>>
    b-flat-transposition transposition=? ]
  [ >lilypond "\\transposition bes" swap subseq? ]
  tri ]
unit-test

! extracting the whole group keeps both staves
{ 2 }
[ group-score 0 extract-part staves>> first staves>>
  length ] unit-test

! cross-staff voice: whole group keeps the marker, one
! staff alone keeps the voice and drops the marker
:: cross-score ( -- score )
    [ c4 q , 1 staff-change , c3 q , 0 staff-change ,
      e4 h , ] voice 1array treble-staff
    [ r w , ] voice 1array bass-staff 2array piano-staff
    1array <score> ;

{ t f t }
[ cross-score 0 extract-part >lilypond
  "\\change Staff" swap subseq?
  cross-score 0 extract-staff-part >lilypond
  "\\change Staff" swap subseq?
  cross-score 0 extract-staff-part validate-score
  empty? ] unit-test

! several parts of one name are ambiguous
[ [ c4 w , ] voice 1array treble-staff "Flute" named
  [ d4 w , ] voice 1array treble-staff "Flute" named
  2array <score> "Flute" extract-part/named ]
[ "several parts named Flute" = ] must-fail-with

! an unnamed part keeps the score subtitle unset
{ f }
[ [ c4 w , ] voice 1array treble-staff 1array <score>
  0 extract-part subtitle>> ] unit-test

! cue notes fill a quarter-or-longer rest from the cue
! part, labeled, small in LilyPond, and do not sound
:: cue-score ( -- score )
    [ r h , c4 h , barline , r e , d4 e , e4 h , f4 q , ] voice
    1array treble-staff "Cello" named
    [ e4 q mf , f4 q , g4 h , barline , a4 q , b4 h. , ]
    voice 1array treble-staff "Violin" named
    2array <score> ;
{ t t t 4 t }
[ cue-score 0 1 extract-part-with-cues
  { [ >lilypond "\\tweak font-size #-3 e'4" swap subseq? ]
    [ >lilypond "\"Violin\"" swap subseq? ]
    [ >lilypond "\\mf" swap subseq? not ]
    [ >sounding length ]
    [ validate-score empty? ] } cleave ] unit-test

! cues into a transposing part print at the part's
! written pitch: a violin c5 cue in a B-flat clarinet
! part prints as d5, and still does not sound
:: transposing-cue-score ( -- score )
    [ r w , barline , d5 w , ] voice
    1array treble-staff b-flat-transposition transposing
    "Clarinet" named
    [ c5 q , e5 , g5 h , barline , c5 w , ] voice
    1array treble-staff "Violin" named
    2array <score> ;

{ t t t }
[ transposing-cue-score 0 1 extract-part-with-cues
  { [ >lilypond "\\tweak font-size #-3 d''4" swap subseq? ]
    [ >lilypond "\\tweak font-size #-3 c''4" swap subseq? not ]
    [ >sounding length 1 = ] } cleave ] unit-test

! the named form, and a span the cue line crosses (the
! eighth rest in bar 2) stays a rest
{ t t }
[ cue-score "Cello" "Violin" extract-part/named-with-cues
  >lilypond
  [ "\\tweak font-size #-3 a'4" swap subseq? not ]
  [ "r8" swap subseq? ] bi ] unit-test

! parts through ensemble grouping; section by group name;
! cues through grouping
:: ensemble-score ( -- score )
    [ c4 q , e4 , g4 h , barline , a4 q , g4 , e4 h , ]
    voice 1array treble-staff "Violin" named
    [ r w , barline , c3 h , g2 , ] voice
    1array bass-staff "Violoncello" named
    2array bracket-group "Strings" named
    [ e5 q , g5 , c6 h , barline , b5 q , g5 , e5 h , ]
    voice 1array treble-staff "Flute" named
    2array bracket-group 1array <score> ;

{ { "Violin" "Violoncello" "Flute" } t t t t }
[ ensemble-score score-part-names
  ensemble-score 1 extract-part subtitle>> "Violoncello" =
  ensemble-score "Strings" extract-part/named
  dup staves>> first ensemble-group?
  swap subtitle>> "Strings" =
  ensemble-score 1 0 extract-part-with-cues >lilypond
  "\\tweak font-size #-3" swap subseq? ] unit-test

! rehearsal marks declared in one part merge into an
! extracted part that rests through them, breaking
! multi-measure rest compression there
:: rehearsal-score ( -- score )
    [ c4 w rehearsal , barline , d4 w , barline ,
      e4 w "B" rehearsal-mark , barline , f4 w , ]
    voice 1array treble-staff "Violin" named
    [ r w , barline , r w , barline , r w , barline ,
      r w , ] voice 1array bass-staff "Cello" named
    2array bracket-group "Strings" named
    1array <score> ;

{ t t t }
[ rehearsal-score "Cello" extract-part/named >lilypond
  dup "\\mark \\default r1" swap subseq?
  swap dup "\\mark \\markup { \\bold \"B\" } r1"
  swap subseq?
  swap "R1*4" swap subseq? not ] unit-test

! the declaring part keeps its own marks once
{ 2 }
[ rehearsal-score "Violin" extract-part/named
  staves>> first voices>> first bars>>
  [ events>> [ marks>> "rehearsal" has-mark? ] any? ]
  filter length ] unit-test
