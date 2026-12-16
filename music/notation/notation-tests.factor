USING: accessors arrays classes combinators kernel make music.notation
       music.notation.model music.notation.pitches sequences
       sequences.generalizations words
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

! key-change folds into the attributes of the bar it heads;
! a second marker at the same boundary replaces the first
{ f "a" "major" 3 }
[ [ a4 q , barline , a3 "major" key-change , cis5 q , ] voice
  bars>> [ bar-key ] map
  dup first swap second
  [ tonic>> pitch-letter ] [ mode>> ] [ key-fifths ] tri ]
unit-test

{ "minor" }
[ [ a3 "major" key-change , a3 "minor" key-change , a4 q , ]
  voice bars>> first bar-key mode>> ]
unit-test

! key-change mid-bar is rejected
[ [ a4 q , a3 "major" key-change , cis5 q , ] voice ] must-fail

! key-change-at sets a bar key on a built voice, original intact
{ f "major" }
[ [ a4 q , barline , cis5 q , ] voice
  dup 1 a3 "major" key-change-at
  [ bars>> second bar-key ]
  [ bars>> second bar-key mode>> ] bi* ]
unit-test

! pedal and sfz marks; pedal span validates
{ t t t }
[ [ c4 q pedal-start sfz , d4 pedal-end , ] cmn
  dup first marks>> "pedal-start" has-mark?
  swap dup first marks>> "sfz" has-mark?
  swap spans-valid? ] unit-test

! time/clef changes fold into bar attributes, accumulate
! with a key change at one boundary; a second marker of
! the same kind replaces the first
{ f { 3 4 } "bass" "major" }
[ [ c4 q , barline , 3 4 time-change , "bass" clef-change ,
    a3 "major" key-change , c3 q , ] voice bars>>
  dup first bar-time swap second
  [ bar-time ] [ bar-clef ] [ bar-key mode>> ] tri ] unit-test

{ { 6 8 } "tenor" }
[ [ 3 4 time-change , 6 8 time-change ,
    "bass" clef-change , "tenor" clef-change , c4 q , ]
  voice bars>> first [ bar-time ] [ bar-clef ] bi ] unit-test

! time changes mid-bar, and trailing changes, are rejected
! (a mid-bar clef-change is allowed: see below)
[ [ c4 q , 3 4 time-change , d4 q , ] voice ] must-fail
[ [ c4 q , 3 4 time-change , d4 q , ] voice ] must-fail
[ [ c4 q , barline , 3 4 time-change , ] voice ] must-fail
[ [ c4 q , barline , "bass" clef-change , ] voice ] must-fail
[ [ 3 4 time-change , ] voice ] must-fail

! invalid meter / clef values are rejected at authoring
[ 3 3 time-change ] must-fail
[ 0 4 time-change ] must-fail
[ "" clef-change ] must-fail

! time-change-at / clef-change-at on a built voice,
! original intact
{ f f { 3 4 } "bass" }
[| | [ c4 q , barline , c4 q , ] voice :> v
  v 1 3 4 time-change-at 1 "bass" clef-change-at :> v'
  v bars>> second bar-time v bars>> second bar-clef
  v' bars>> second bar-time v' bars>> second bar-clef ]
unit-test

! score header words set clones; defaults are f
{ f f f f "T" "C" "Op. 1" "paper" f }
[| | { } <score> :> score
  score title>> score composer>> score opus>> score paper>>
  score "T" score-title "C" score-composer "Op. 1" score-opus
  "paper" score-paper :> headed
  headed title>> headed composer>> headed opus>>
  headed paper>> score title>> ] unit-test

! text marks carry string value and placement; modifier
! order is free and rests/chords take them too
{ "text" "dolce" "above" "below" "above" }
[| | [ c4 q "dolce" text-above , d4 "a tempo" text-below ,
    r "rit." text-above , ] cmn :> events
  events first marks>> first
  { [ kind>> ] [ value>> ] [ placement>> ] } cleave
  events second marks>> first placement>>
  events third marks>> first placement>> ]
unit-test

[ c4 q "" text-above ] must-fail
[ c4 q 123 text-below ] must-fail

! jump signs fold into bar attributes: segno/coda head
! their bar, fine/to-coda/instructions tail theirs
{ { { "fine" } { "segno" "to-coda" } { "ds-al-coda" }
    { "coda" } } }
[ [ c4 q , fine , barline , segno , d4 q , to-coda ,
    barline , e4 q , ds-al-coda , barline , coda , f4 q , ]
  voice bars>> [ bar-jump-markers ] map ] unit-test

! a tail sign after a barline tails the previous bar
{ { { "dc-al-fine" } } { { "fine" } { } } }
[ [ c4 q , barline , dc-al-fine , ] voice
  bars>> [ bar-jump-markers ] map
  [ c4 q , barline , fine , d4 q , ] voice
  bars>> [ bar-jump-markers ] map ] unit-test

! misplaced jump signs are rejected: segno mid-bar,
! events after fine in its bar, trailing segno
[ [ c4 q , segno , d4 q , ] voice ] must-fail
[ [ c4 q , fine , d4 q , ] voice ] must-fail
[ [ c4 q , barline , segno , ] voice ] must-fail
[ [ c4 q , fine , a3 "major" key-change , d4 q , ] voice ]
must-fail

! jump-marker-at on a built voice, original intact
{ { } { "fine" } }
[ [ c4 q , barline , d4 q , ] voice
  dup 0 "fine" jump-marker-at
  [ bars>> first bar-jump-markers ]
  [ bars>> first bar-jump-markers ] bi* ] unit-test

! dur sets durations the letter words do not cover
{ 1/32 7/16 }
[ c4 1/32 dur duration>> r 7/16 dur duration>> ] unit-test

! repeat-times / repeat-endings are the general repeats
{ 3 { { } { } { } } 3 }
[ [ c4 q , ] 3 repeat-times
  [ alternatives>> length ] [ alternatives>> ] bi
  [ c4 q , ] { [ d4 q , ] [ e4 q , ] [ f4 q , ] }
  repeat-endings alternatives>> length ] unit-test

[ [ c4 q , ] 0 repeat-times ] must-fail

! mid-bar clef-change stays in the event sequence; at a
! bar boundary it folds into the bar attributes as before
{ { f t f } "bass" f }
[ [ c4 q , "bass" clef-change , d4 q , ] voice
  bars>> first events>> [ clef-change-marker? ] map
  [ "bass" clef-change , c3 q , ] voice
  bars>> first dup bar-clef swap events>> first
  clef-change-marker? ] unit-test

! staff-change authoring and index checking
{ 1 }
[ [ c4 q , 1 staff-change , d4 q , ] voice
  bars>> first events>> second staff>> ] unit-test
[ -1 staff-change ] must-fail
[ 1.5 staff-change ] must-fail

! -at-event insertion: position, original unmutated
{ { f t f } 2 }
[ [ c4 q , d4 q , ] voice dup
  0 1 "bass" clef-change-at-event
  bars>> first events>> [ clef-change-marker? ] map
  swap bars>> first events>> length ] unit-test
[ [ c4 q , ] voice 0 2 "bass" clef-change-at-event ]
must-fail

! tempo authoring words and their validation
{ { "metronome" "ritardando-start" "ritardando-end"
    "a-tempo" } }
[ [ c4 q 1/4 72 metronome , d4 60 ritardando-start ,
    e4 ritardando-end , f4 a-tempo , ] cmn
  [ marks>> first kind>> ] map ] unit-test
[ c4 q 1/4 0 metronome ] must-fail
[ c4 q 0 ritardando-start ] must-fail

! lyrics: conventions, verse, extender word, replacement
{ { { 1 "a" "begin" f } { 2 "b" "middle" t } }
  { { 1 "la" "single" t } } }
[ [ c4 q "a-" lyric 2 "-b-_" lyric-verse ,
    d4 "la" lyric lyric-extend , ] cmn
  [ event-lyric-marks [ value>>
      { [ verse>> ] [ text>> ] [ syllabic>> ] [ extend>> ] }
      cleave 4array ] map ] map
  first2 ]
unit-test
{ 1 "second" }
[ c4 q "first" lyric "second" lyric event-lyric-marks
  [ length ] [ first value>> text>> ] bi ]
unit-test
[ r q "a" lyric ] must-fail
[ c4 q "" lyric ] must-fail
[ c4 q "-" lyric ] must-fail
[ c4 q 0 "a" lyric-verse ] must-fail
[ c4 q lyric-extend ] must-fail

! lyric on a chord head moves to the chord event
{ { "a" } { 0 0 } }
[ [ c4 "a" lyric , e4 , ] cmn-raw chord q
  [ event-lyric-marks [ value>> text>> ] map ]
  [ heads>> [ marks>> length ] map ] bi ]
unit-test

! lyric-line: rests, grace and tied continuations skip;
! tuplets walk through; fewer syllables is partial
{ { "a-" f "-men" f "la" f f } }
[ [ c4 q , d4 grace , d4 , r , e4 tie , e4 , f4 , ] voice
  { "a-" "-men" "la" } lyric-line
  bars>> first events>> [ event-lyric-marks
      dup empty? [ drop f ]
      [ first value>> lyric-syllable>text ] if ] map ]
unit-test
! lyric-line: a bare "_" consumes one note without a
! syllable (untied melisma continuation)
{ { "la_" f "men" } }
[ [ c4 q , d4 , e4 , ] voice
  { "la_" "_" "men" } lyric-line
  bars>> first events>> [ event-lyric-marks
      dup empty? [ drop f ]
      [ first value>> lyric-syllable>text ] if ] map ]
unit-test
[ [ c4 q , ] voice { "a" "b" } lyric-line ] must-fail
[ [ c4 q "a" lyric , ] voice { "b" } lyric-line ] must-fail

! transposing instruments: presets, modifier on staff and
! group, original not mutated, invalid interval throws
{ { { -1 -2 9/10 } { -2 -3 5/6 } { -4 -7 2/3 }
    { -5 -9 3/5 } { -8 -14 9/20 } } }
[ b-flat-transposition a-transposition f-transposition
  e-flat-alto-transposition b-flat-tenor-transposition
  5 narray [ [ dstep>> ] [ dsemi>> ] [ ratio>> ] tri 3array ]
  map ] unit-test

{ t f }
[ [ c4 q , ] voice 1array treble-staff dup
  b-flat-transposition transposing transposition>>
  b-flat-transposition transposition=? swap
  transposition>> ] unit-test

{ t }
[ [ c4 q , ] voice 1array treble-staff 1array piano-staff
  f-transposition transposing transposition>>
  f-transposition transposition=? ] unit-test

[ [ c4 q , ] voice 0 0 2 interval boa transposing ] must-fail
[ [ c4 q , ] voice 1array treble-staff
  0 0 2 interval boa transposing ] must-fail

! part names, subtitle, rest compression: clone semantics
{ "Flute" f "Part" t }
[ [ c4 q , ] voice 1array treble-staff
  dup "Flute" named name>> swap
  dup name>> swap
  1array <score> "Part" score-subtitle
  [ subtitle>> ] [ score-compress-rests compress-rests?>> ]
  bi ] unit-test

[ [ c4 q , ] voice "Flute" named ] must-fail
[ [ c4 q , ] voice 1array treble-staff "" named ] must-fail

! string technique marks
{ { "down-bow" "up-bow" "pizzicato" "arco" } }
[ [ g4 q down-bow , a4 q up-bow , b4 q pizzicato ,
    c5 q arco , ] voice bars>> first events>>
  [ marks>> first kind>> ] map ] unit-test

! cue mark
{ "cue" }
[ [ e4 q cue , ] voice bars>> first events>> first
  marks>> first kind>> ] unit-test

! ensemble groups: bracket/brace/choir forms and the
! general constructor; kind follows barline connection
{ { { "StaffGroup" "bracket" t }
    { "StaffGroup" "brace" t }
    { "ChoirStaff" "bracket" f }
    { "ChoirStaff" f f } } }
[ [ c4 q , ] voice 1array treble-staff
  [ e4 q , ] voice 1array treble-staff 2array
  { [ bracket-group
      { [ kind>> ] [ delimiter>> ] [ barline?>> ] }
      cleave 3array ]
    [ brace-group
      { [ kind>> ] [ delimiter>> ] [ barline?>> ] }
      cleave 3array ]
    [ choir-group
      { [ kind>> ] [ delimiter>> ] [ barline?>> ] }
      cleave 3array ]
    [ f f make-ensemble-group
      { [ kind>> ] [ delimiter>> ] [ barline?>> ] }
      cleave 3array ] } cleave 4 narray ] unit-test

! ensemble groups nest, take a name and a transposition
{ t "Strings" t }
[ [ c4 q , ] voice 1array treble-staff
  [ e4 q , ] voice 1array treble-staff 2array bracket-group
  [ g3 q , ] voice 1array bass-staff
  [ c3 q , ] voice 1array bass-staff 2array bracket-group
  2array bracket-group "Strings" named
  b-flat-transposition transposing
  { [ ensemble-group? ] [ name>> ]
    [ transposition>> interval? ] } cleave ] unit-test

! invalid ensemble declarations throw at authoring
[ [ c4 q , ] voice 1array treble-staff 1array bracket-group ]
[ "ensemble group bundles fewer than two items" = ]
must-fail-with
[ [ c4 q , ] voice 1array treble-staff
  [ e4 q , ] voice 1array treble-staff 2array
  "line" t make-ensemble-group ]
[ "ensemble delimiter is not bracket, brace or f" = ]
must-fail-with

! rehearsal authoring: automatic, letter, number; a
! second mark replaces the first
{ f "B" 12 1 }
[ c4 q rehearsal marks>> "rehearsal" find-mark value>>
  c4 q "B" rehearsal-mark marks>> "rehearsal" find-mark
  value>>
  c4 q rehearsal 12 rehearsal-mark marks>>
  "rehearsal" find-mark value>>
  c4 q rehearsal "B" rehearsal-mark marks>>
  [ kind>> "rehearsal" = ] filter length ] unit-test

[ c4 q "" rehearsal-mark ] must-fail
[ c4 q 0 rehearsal-mark ] must-fail
[ c4 q -2 rehearsal-mark ] must-fail

! notehead authoring on a note and a chord head, replace
! semantics, and the parenthesized accidental mark
{ "x" "normal" "diamond" t }
[ c4 q "x" notehead marks>> "notehead" find-mark value>>
  c4 q "x" notehead "normal" notehead marks>>
  "notehead" find-mark value>>
  [ c4 "diamond" notehead , e4 , ] cmn-raw chord
  heads>> first marks>> "notehead" find-mark value>>
  fis4 q parenthesized-accidental marks>>
  "parenthesized-accidental" has-mark? ] unit-test

[ c4 q "slash" notehead ] must-fail
[ r q "x" notehead ] must-fail
[ [ c4 , e4 , ] cmn-raw chord q "x" notehead ] must-fail

! Duration letter values are named constants (Space sync
! reads them); dotted words are 3/2 of the plain value.
{ 1 1/4 1/16 }
[ "w" duration-values at "q" duration-values at
  "s" duration-values at ] unit-test
