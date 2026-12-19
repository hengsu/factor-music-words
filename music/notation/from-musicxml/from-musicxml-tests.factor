USING: accessors arrays assocs base64 combinators continuations
       io.directories io.encodings.binary io.encodings.utf8
       io.files io.files.temp kernel locals make math
       math.parser
       music.notation music.notation.from-musicxml
       music.notation.lilypond music.notation.model
       music.notation.musicxml music.notation.pitches
       music.notation.sounding music.notation.tuning sequences
       sequences.generalizations sorting splitting
       tools.test ;
IN: music.notation.from-musicxml.tests

:: voices-of ( score -- voices )
    score staves>> [ dup staff-group? [ staves>> ] [ 1array ] if ]
    map concat [ voices>> ] map concat ;

:: roundtrip ( score -- score' )
    score >musicxml musicxml>notation-score ;

:: sounding-eq? ( score score' -- ? )
    score voices-of [ >sounding >array ] map >array
    score' voices-of [ >sounding >array ] map >array = ;

:: mark-kinds ( score -- seq )
    score voices-of [ bars>> [ events>> ] map concat ] map concat
    [ dup chord-event?
      [ [ marks>> ] [ heads>> [ marks>> ] map concat ] bi append ]
      [ dup tuplet-group? [ events>> [ marks>> ] map concat ]
        [ dup repeat-section?
          [ [ body>> ] [ alternatives>> concat ] bi append
            [ marks>> ] map concat ]
          [ marks>> ] if ] if ] if ]
    map concat [ kind>> ] map sort ;

: contains? ( string fragment -- ? ) swap subseq? ;

! --- synthetic round-trip: pickup, voices, chord, tie,
! triplet, volta, key/time/clef change, ottava, grace,
! spacer, dynamics, hairpin, slur, fingering, text, header
: synthetic ( -- score )
    [ c4 q tie , barline ,
      c4 q pp cresc-start ,
      [ e4 , g4 , ] cmn-raw chord q slur-start , barline ,
      [ c5 e , d5 e , e5 e , ] cmn-raw triplet ,
      g4 q forte slur-end 3 fingering , barline ,
      [ a4 q , b4 q , ] [ c5 h , ] [ d5 h , ] repeat-volta ,
      barline ,
      a3 "major" key-change , 3 4 time-change ,
      "bass" clef-change , cis3 q , d3 q , e3 q , barline ,
      c6 q ottava-up , d6 q , e6 q ottava-end , barline ,
      b3 s acciaccatura , c4 q "dolce" text-above fermata ,
      spacer q , r q , ]
    voice stem-up
    [ e3 q , barline , g3 h , barline , g3 h , barline ,
      [ a3 h , ] [ e3 h , ] [ f3 h , ] repeat-volta , barline ,
      a2 h. , barline , c3 h. , barline , g2 h. , ]
    voice stem-down
    2array treble-staff 1array <score>
    { 2 4 } >>time 1/4 pickup
    "Synthetic" score-title "A. Composer" score-composer
    "Op. 1" score-opus ;

:: synthetic-check ( -- a b c d e )
    synthetic :> orig
    orig roundtrip :> back
    orig back sounding-eq?
    orig >lilypond back >lilypond =
    orig mark-kinds back mark-kinds =
    back title>> "Synthetic" =
    back partial>> 1/4 = ;

{ t t t t t } [ synthetic-check ] unit-test

! --- explicit hairpin end sharing an event with a dynamic
! round-trips (wedge stop prints after the dynamic); a
! hairpin closed by a dynamic alone gains no end mark
: hairpin-end-score ( -- score )
    [ c4 q pp cresc-start , d4 q cresc-end sfz ,
      e4 q dim-start , f4 q forte , ]
    voice 1array treble-staff 1array <score> { 4 4 } >>time ;

{ t } [ hairpin-end-score dup roundtrip mark-kinds
        swap mark-kinds = ] unit-test

! --- jumps and plain repeat times=3 round-trip
: jump-score ( -- score )
    [ c4 q , d4 q , barline ,
      segno , e4 q , f4 q , fine , barline ,
      g4 q , a4 q , ds-al-fine , ]
    voice 1array treble-staff 1array <score> { 2 4 } >>time ;

:: jump-check ( -- a b )
    jump-score :> orig
    orig roundtrip :> back
    orig back sounding-eq?
    orig >lilypond back >lilypond = ;

{ t t } [ jump-check ] unit-test

: repeat3-score ( -- score )
    [ [ c4 q , d4 q , ] cmn-raw { { } { } { } }
      repeat-section boa , barline , g4 h , ]
    voice 1array treble-staff 1array <score> { 2 4 } >>time ;

:: repeat3-check ( -- a b )
    repeat3-score :> orig
    orig roundtrip :> back
    orig back sounding-eq?
    back voices-of first bars>> first events>> first
    alternatives>> length ;

{ t 3 } [ repeat3-check ] unit-test

! --- external-style file: divisions 480, default-x, credit
! words, harmony/print/unknown elements ignored, lyric read,
! quarter-tone alter, forced accidental, beam, measure
! rest, forward gap spacer, piano staff-group
: external-xml ( -- string )
    { "<?xml version=\"1.0\" encoding=\"UTF-8\"?>"
    "<score-partwise version=\"3.1\">"
    "<work><work-title>External Title</work-title></work>"
    "<identification><creator type=\"composer\">Ext Composer"
    "</creator><encoding><software>MuseScore 4.0</software>"
    "</encoding></identification>"
    "<credit page=\"1\"><credit-words default-x=\"100\" "
    "default-y=\"200\">External Title</credit-words></credit>"
    "<part-list><score-part id=\"P1\"><part-name>Piano"
    "</part-name></score-part></part-list>"
    "<part id=\"P1\"><measure number=\"1\" width=\"200\">"
    "<print><system-layout/></print>"
    "<attributes><divisions>480</divisions>"
    "<key><fifths>1</fifths></key>"
    "<time><beats>3</beats><beat-type>4</beat-type></time>"
    "<staves>2</staves>"
    "<clef number=\"1\"><sign>G</sign><line>2</line></clef>"
    "<clef number=\"2\"><sign>F</sign><line>4</line></clef>"
    "</attributes>"
    "<harmony><root><root-step>G</root-step></root>"
    "<kind>major</kind></harmony>"
    "<direction placement=\"below\"><direction-type>"
    "<dynamics default-x=\"10\"><mf/></dynamics>"
    "</direction-type><staff>1</staff></direction>"
    "<note default-x=\"50\"><pitch><step>F</step><alter>1"
    "</alter><octave>4</octave></pitch><duration>480</duration>"
    "<voice>1</voice><type>quarter</type><stem>up</stem>"
    "<staff>1</staff><notations><articulations><accent/>"
    "</articulations></notations>"
    "<lyric><text>la</text></lyric></note>"
    "<note><pitch><step>C</step><alter>0.5</alter>"
    "<octave>5</octave></pitch><duration>240</duration>"
    "<voice>1</voice><type>eighth</type>"
    "<accidental>quarter-sharp</accidental><stem>up</stem>"
    "<staff>1</staff><beam number=\"1\">begin</beam></note>"
    "<note><pitch><step>D</step><octave>5</octave></pitch>"
    "<duration>240</duration><voice>1</voice><type>eighth</type>"
    "<stem>up</stem><staff>1</staff>"
    "<beam number=\"1\">end</beam></note>"
    "<note><pitch><step>G</step><octave>4</octave></pitch>"
    "<duration>480</duration><voice>1</voice><type>quarter</type>"
    "<accidental>natural</accidental><stem>up</stem>"
    "<staff>1</staff></note>"
    "<backup><duration>1440</duration></backup>"
    "<note><pitch><step>G</step><octave>2</octave></pitch>"
    "<duration>1440</duration><voice>2</voice><type>half</type>"
    "<dot/><staff>2</staff></note>"
    "<unknown-element foo=\"bar\"><nested>text</nested>"
    "</unknown-element></measure>"
    "<measure number=\"2\">"
    "<note><rest measure=\"yes\"/><duration>1440</duration>"
    "<voice>1</voice><staff>1</staff></note>"
    "<backup><duration>1440</duration></backup>"
    "<forward><duration>480</duration><voice>2</voice>"
    "<staff>2</staff></forward>"
    "<note><pitch><step>D</step><octave>3</octave></pitch>"
    "<duration>960</duration><voice>2</voice><type>half</type>"
    "<staff>2</staff></note>"
    "</measure></part></score-partwise>"
    } concat ;

:: external-check ( -- a b c d e f g h )
    external-xml musicxml>notation-score :> score
    score >lilypond :> ly
    score title>> "External Title" =
    score composer>> "Ext Composer" =
    score tonic>> step>> 32 =
    score mode>> "major" =
    score staves>> first kind>> "PianoStaff" =
    ly "cih''8[" contains?
    ly "g'!4" contains?
    ly "s4 d2" contains? ;

{ t t t t t t t t } [ external-check ] unit-test

! --- key derivation: fifths + mode to tonic spelling.
! -3 minor is C minor, 2 dorian is E dorian, mode none
! and absent mode read as major.
:: key-xml ( fifths mode -- string )
    "<score-partwise><part id=\"P1\"><measure number=\"1\">"
    "<attributes><divisions>480</divisions><key><fifths>"
    append fifths number>string append "</fifths>" append
    mode [ "<mode>" append mode append "</mode>" append ] when
    "</key><time><beats>4</beats><beat-type>4</beat-type>"
    append "</time></attributes>" append
    "<note><pitch><step>C</step><octave>4</octave></pitch>"
    append "<duration>480</duration><voice>1</voice>" append
    "<type>quarter</type></note>" append
    "</measure></part></score-partwise>" append ;

:: key-of ( fifths mode -- triple )
    fifths mode key-xml musicxml>notation-score :> score
    score tonic>> step>> score tonic>> semi>> score mode>>
    3array ;

{ { 28 0 "minor" } } [ -3 "minor" key-of ] unit-test
{ { 30 4 "dorian" } } [ 2 "dorian" key-of ] unit-test
{ { 33 9 "major" } } [ 3 "none" key-of ] unit-test
{ { 28 0 "major" } } [ 0 f key-of ] unit-test

! --- ratio re-derivation: A minor tonic A4 is 5/3 under
! the C-anchored triadic table, E5 above it 15/8 * 2.
:: ratio-check ( -- a b )
    { "<score-partwise><part id=\"P1\"><measure number=\"1\">"
      "<attributes><divisions>480</divisions>"
      "<key><fifths>0</fifths><mode>minor</mode></key>"
      "<time><beats>4</beats><beat-type>4</beat-type></time>"
      "</attributes>"
      "<note><pitch><step>A</step><octave>4</octave></pitch>"
      "<duration>480</duration><voice>1</voice>"
      "<type>quarter</type></note>"
      "<note><pitch><step>E</step><octave>5</octave></pitch>"
      "<duration>480</duration><voice>1</voice>"
      "<type>quarter</type></note>"
      "</measure></part></score-partwise>" } concat
    musicxml>notation-score :> score
    score tonic>> ratio>>
    score voices-of first bars>> first events>> second
    pitch>> ratio>> ;

{ 5/3 5/2 } [ ratio-check ] unit-test

! --- cautionary accidental, pedal, phrase slur, text below,
! diminuendo closing on a dynamic, plain grace
: marks-score ( -- score )
    [ c4 q cautionary-accidental , d4 q pedal-start ,
      e4 q phrase-slur-start , f4 q phrase-slur-end pedal-end ,
      barline ,
      g4 q dim-start , a4 q , b4 q piano , barline ,
      d5 s grace , c5 h "dolce" text-below , ]
    voice 1array treble-staff 1array <score> { 4 4 } >>time ;

:: marks-check ( -- a b c d e )
    marks-score :> orig
    orig roundtrip :> back
    orig back sounding-eq?
    orig mark-kinds back mark-kinds =
    [ c4 q , ] voice 1array treble-staff 1array <score>
    roundtrip voices-of length 1 =
    { "<score-partwise><part id=\"P1\"><measure number=\"1\">"
      "<attributes><divisions>480</divisions></attributes>"
      "<note><unpitched><display-step>B</display-step>"
      "<display-octave>4</display-octave></unpitched>"
      "<duration>480</duration><voice>1</voice>"
      "<type>quarter</type></note>"
      "<note><pitch><step>C</step><octave>4</octave></pitch>"
      "<duration>480</duration><voice>1</voice>"
      "<type>quarter</type></note>"
      "</measure></part></score-partwise>" } concat
    musicxml>notation-score voices-of first bars>> first
    events>> length 2 =
    [ "<score-opus/>" musicxml>notation-score ]
    [ drop t ] recover ;

{ t t t t t } [ marks-check ] unit-test

! ornament and arpeggio marks round-trip (prall via
! inverted-mordent)
: ornament-score ( -- score )
    [ b4 e prall , c5 e. mordent , d4 q turn , e4 q trill ,
      [ c4 , e4 , g4 , ] cmn-raw chord w arpeggio fermata , ]
    voice 1array treble-staff 1array <score> { 4 4 } >>time ;

:: ornament-check ( -- a b )
    ornament-score :> orig
    orig roundtrip :> back
    orig back sounding-eq?
    orig mark-kinds back mark-kinds = ;

{ t t } [ ornament-check ] unit-test

! cross-staff + mid-bar clef round-trip through MusicXML:
! sounding and LilyPond (named staves, \change, \clef
! position) both survive
:: cross-score ( -- score )
    [ [ c5 q , "bass" clef-change , d5 q , 1 staff-change ,
        c3 q , barline , 0 staff-change , e5 q , ] voice
      1array treble-staff
      [ c3 q , barline , d3 q , ] voice 1array bass-staff
      2array piano-staff 1array <score> ] call ;
{ t t }
[| | cross-score :> orig
  orig roundtrip :> back
  orig back sounding-eq?
  orig >lilypond back >lilypond = ] unit-test

! tempo directions round-trip: metronome, rit. span with
! target from the end sound tempo, a tempo
{ t t }
[| | [ [ c4 q 1/4 72 metronome , d4 60 ritardando-start ,
         e4 ritardando-end , f4 a-tempo , ] voice
       1array treble-staff 1array <score> ] call :> orig
  orig roundtrip :> back
  orig >lilypond back >lilypond =
  back score-voices first bars>> first events>>
  [ marks>> [ kind>> ] map ] map concat
  { "metronome" "ritardando-start" "ritardando-end"
    "a-tempo" } = ] unit-test

! lyrics round-trip: verses, hyphenation, extender and a
! chord syllable (first head in the file, chord event in
! the model) reproduce the same LilyPond
{ t t }
[| | [ [ c4 q "a-" lyric 2 "b-" lyric-verse ,
         d4 "-men" lyric , e4 "la_" lyric , f4 ,
         barline ,
         [ g4 , b4 , ] cmn-raw chord h "chord" lyric ,
         r h , ] voice
       1array treble-staff 1array <score> ] call :> orig
  orig roundtrip :> back
  orig >lilypond back >lilypond =
  back score-voices first bars>> second events>> first
  event-lyric-marks first value>> text>> "chord" = ]
unit-test

! transposition round-trip: written pitch/key in the file,
! transpose element back as the staff interval with the
! preset ratio re-derived; concert sounding and LilyPond
! (written, with \transposition) both reproduce
{ t t t }
[| | d4 [ [ d5 q , fis5 , a5 h , ] voice ] with-tonic
  1array treble-staff
  b-flat-transposition transposing 1array <score>
  d4 >>tonic :> orig
  orig roundtrip :> back
  back staves>> first transposition>>
  b-flat-transposition transposition=?
  orig >sounding back >sounding =
  orig >lilypond back >lilypond = ] unit-test

! a transposing part written in another key inside the
! score re-derives ratios under its own written-key tonic:
! violin in A major, clarinet in A written in C major
{ t t }
[| | a4 [ [ e5 q , cis5 , a4 h , ] voice ] with-tonic
  1array treble-staff "Violin" named
  c4 [ [ c4 "major" key-change ,
         g5 q , e5 , c5 h , ] voice ] with-tonic
  1array treble-staff a-transposition transposing
  "Clarinet in A" named
  2array <score> a4 >>tonic :> orig
  orig roundtrip :> back
  orig >sounding back >sounding =
  orig >lilypond back >lilypond = ] unit-test

! octave-change form round-trips to the tenor interval
{ t }
[| | [ c4 q , ] voice 1array treble-staff
  b-flat-tenor-transposition transposing 1array <score>
  roundtrip staves>> first transposition>>
  b-flat-tenor-transposition transposition=? ] unit-test

! numbered transpose elements in one part read back per
! staff
{ t t }
[| | [ c5 q , ] voice 1array treble-staff
  b-flat-transposition transposing
  [ c3 q , ] voice 1array bass-staff
  f-transposition transposing
  2array piano-staff 1array <score> roundtrip
  staves>> first staves>> :> staves
  staves first transposition>>
  b-flat-transposition transposition=?
  staves second transposition>>
  f-transposition transposition=? ] unit-test

! part name round-trips; exporter defaults stay unnamed
{ "Flute" f f }
[ [ c4 w , ] voice 1array treble-staff "Flute" named
  1array <score> roundtrip staves>> first name>>
  [ c4 w , ] voice 1array treble-staff 1array <score>
  roundtrip staves>> first name>>
  [ c4 w , ] voice 1array treble-staff
  [ c3 w , ] voice 1array bass-staff 2array piano-staff
  1array <score> roundtrip staves>> first name>> ]
unit-test

! string technique round-trips through MusicXML
{ t }
[ [ g4 q down-bow , a4 q up-bow , b4 q pizzicato ,
    c5 q arco , ] voice 1array treble-staff 1array <score>
  dup >musicxml musicxml>notation-score >lilypond
  swap >lilypond = ] unit-test

! a measure ending in a triplet imports (the trailing
! spacer check must not read marks off the tuplet-group)
{ t }
[ [ [ c4 e , d4 e , e4 e , ] cmn-raw triplet , r q , barline ,
    r q , [ c4 e , d4 e , e4 e , ] cmn-raw triplet , ] voice
  1array treble-staff 1array <score>
  dup >musicxml musicxml>notation-score >sounding
  swap >sounding = ] unit-test

! cue notes round-trip through MusicXML and stay silent
{ t t }
[ [ e4 q cue , c4 q , ] voice 1array treble-staff
  1array <score>
  { [ dup >musicxml musicxml>notation-score >lilypond
      swap >lilypond = ]
    [ dup >musicxml musicxml>notation-score >sounding
      swap >sounding = ] } cleave ] unit-test

! part-group reads back as ensemble-group, nested, with
! name/delimiter/barline; lilypond round-trips
{ t t t }
[| | [ c4 q , ] voice 1array treble-staff "Vn1" named
  [ e4 q , ] voice 1array treble-staff "Vn2" named
  2array bracket-group "Strings" named
  [ g3 q , ] voice 1array bass-staff "Vc" named
  [ c3 q , ] voice 1array bass-staff "Cb" named
  2array choir-group "Low" named
  2array bracket-group 1array <score> :> original
  original roundtrip :> back
  back staves>> first ensemble-group?
  back staves>> first staves>> first name>> "Strings" =
  back >lilypond original >lilypond = ] unit-test

! external part-group forms: square reads as bracket,
! absent group-barline as connected, an unclosed group
! closes at the end, a one-part group dissolves
{ t t }
[ "<?xml version=\"1.0\" encoding=\"UTF-8\"?>"
  "<score-partwise version=\"4.0\"><part-list>"
  "<part-group type=\"start\" number=\"1\">"
  "<group-symbol>square</group-symbol></part-group>"
  "<score-part id=\"P1\"><part-name>A</part-name></score-part>"
  "<score-part id=\"P2\"><part-name>B</part-name></score-part>"
  "</part-list>"
  "<part id=\"P1\"><measure number=\"1\"><note><pitch>"
  "<step>C</step><octave>4</octave></pitch><duration>1</duration>"
  "<type>quarter</type></note></measure></part>"
  "<part id=\"P2\"><measure number=\"1\"><note><pitch>"
  "<step>E</step><octave>4</octave></pitch><duration>1</duration>"
  "<type>quarter</type></note></measure></part>"
  "</score-partwise>" 14 narray concat
  musicxml>notation-score staves>> first
  dup ensemble-group?
  swap dup delimiter>> "bracket" =
  swap barline?>> and ] unit-test

! --- rehearsal marks, parenthesized accidental,
! notehead changes round-trip. An automatic rehearsal
! mark exports as its letter and returns explicit.
: notation-elements-score ( -- score )
    [ c4 q "A" rehearsal-mark , fis4 q
        parenthesized-accidental ,
      g4 q "x" notehead , a4 q "harmonic" notehead ,
      barline ,
      b4 q 12 rehearsal-mark ,
      [ c5 "diamond" notehead ,
        fis5 cautionary-accidental
          parenthesized-accidental , ]
      cmn-raw chord h , d5 q "normal" notehead , ]
    voice 1array treble-staff 1array <score> ;

:: notation-elements-check ( -- a b c d e )
    notation-elements-score :> orig
    orig roundtrip :> back
    orig back sounding-eq?
    orig mark-kinds back mark-kinds =
    back voices-of first bars>> first events>> first
    marks>> "rehearsal" find-mark value>> "A" =
    back voices-of first bars>> second events>> first
    marks>> "rehearsal" find-mark value>> 12 =
    [ c4 q rehearsal , d4 q rehearsal , ] voice
    1array treble-staff 1array <score> roundtrip
    voices-of first bars>> first events>>
    [ marks>> "rehearsal" find-mark value>> ] map
    { "A" "B" } = ;

{ t t t t t } [ notation-elements-check ] unit-test

! a rehearsal direction from another exporter reads as
! a rehearsal mark, not free text
{ "B" }
[ { "<score-partwise><part-list><score-part id=\"P1\">"
    "<part-name>Staff</part-name></score-part></part-list>"
    "<part id=\"P1\"><measure number=\"1\">"
    "<direction placement=\"above\"><direction-type>"
    "<rehearsal>B</rehearsal></direction-type></direction>"
    "<note><pitch><step>C</step><octave>4</octave></pitch>"
    "<duration>1920</duration><voice>1</voice>"
    "<type>quarter</type></note></measure></part>"
    "</score-partwise>" } concat
  musicxml>notation-score voices-of first bars>> first
  events>> first marks>> "rehearsal" find-mark value>> ]
unit-test

! --- corpus hardening (2026-12-15): real-file shapes ---
! compressed .mxl (zip + container.xml rootfile, deflated).
! The fixture is stored as base64 text
! (corpus-fixture.mxl.b64) because the snapshot push
! rejects non-UTF-8 files; decoding it to a temp file
! keeps the import coverage byte for byte.
:: corpus-fixture-score ( -- score )
    "music/notation/from-musicxml/corpus-fixture.mxl.b64"
    utf8 file-contents split-words concat base64>
    "corpus-fixture.mxl" temp-file :> path
    path binary set-file-contents
    path [ musicxml-file>notation-score ]
    [ path delete-file ] finally ;

{ 3 }
[ corpus-fixture-score voices-of first bars>>
  first events>> length ] unit-test

:: corpus-xml ( measures -- score )
    { "<score-partwise><part-list><score-part id=\"P1\">"
      "<part-name>Staff</part-name></score-part></part-list>"
      "<part id=\"P1\">" } concat measures append
    "</part></score-partwise>" append
    musicxml>notation-score ;

: corpus-note ( step -- string )
    "<note><pitch><step>" swap append
    "</step><octave>4</octave></pitch><duration>4</duration>"
    append "<voice>1</voice><type>whole</type></note>" append ;

! repeat with discontinue ending and a plain measure after
! it, and the same with empty ending numbers: both import
! as a volta repeat plus the trailing bar (5 soundings)
:: repeat-discontinue-check ( -- a b )
    { "<measure number=\"1\"><attributes><divisions>1</divisions>"
      "<time><beats>4</beats><beat-type>4</beat-type></time>"
      "</attributes><barline location=\"left\">"
      "<repeat direction=\"forward\"/></barline>" } concat
    "C" corpus-note append "</measure>" append
    "<measure number=\"2\"><barline location=\"left\">" append
    "<ending number=\"1\" type=\"start\"/></barline>" append
    "D" corpus-note append
    "<barline><ending number=\"1\" type=\"stop\"/>" append
    "<repeat direction=\"backward\"/></barline></measure>" append
    "<measure number=\"3\"><barline location=\"left\">" append
    "<ending number=\"2\" type=\"start\"/></barline>" append
    "E" corpus-note append
    "<barline><ending number=\"2\" type=\"discontinue\"/>" append
    "</barline></measure>" append
    "<measure number=\"4\">" append "F" corpus-note append
    "</measure>" append corpus-xml >sounding length 5 =
    { "<measure number=\"1\"><attributes><divisions>1</divisions>"
      "<time><beats>4</beats><beat-type>4</beat-type></time>"
      "</attributes><barline location=\"left\">"
      "<repeat direction=\"forward\"/></barline>" } concat
    "C" corpus-note append "</measure>" append
    "<measure number=\"2\"><barline location=\"left\">" append
    "<ending number=\"\" type=\"start\"/></barline>" append
    "D" corpus-note append
    "<barline><ending number=\"\" type=\"stop\"/>" append
    "<repeat direction=\"backward\"/></barline></measure>" append
    "<measure number=\"3\"><barline location=\"left\">" append
    "<ending number=\"\" type=\"start\"/></barline>" append
    "E" corpus-note append
    "<barline><ending number=\"\" type=\"discontinue\"/>" append
    "</barline></measure>" append
    "<measure number=\"4\">" append "F" corpus-note append
    "</measure>" append corpus-xml >sounding length 5 = ;

{ t t } [ repeat-discontinue-check ] unit-test

! key signature beyond seven sharps, french/tab/percussion
! clefs, and a spelling outside the triadic table import
! without throwing
:: corpus-attributes-check ( -- a b c )
    { "<measure number=\"1\"><attributes><divisions>1</divisions>"
      "<key><fifths>11</fifths></key>"
      "<time><beats>4</beats><beat-type>4</beat-type></time>"
      "<clef><sign>G</sign><line>1</line></clef></attributes>" }
    concat
    "<note><pitch><step>F</step><alter>2</alter>" append
    "<octave>4</octave></pitch><duration>4</duration>" append
    "<voice>1</voice><type>whole</type></note></measure>" append
    corpus-xml dup >musicxml drop
    voices-of first bars>> first events>> first pitch>>
    semi>> 7 =
    { "<measure number=\"1\"><attributes><divisions>1</divisions>"
      "<time><beats>4</beats><beat-type>4</beat-type></time>"
      "<clef><sign>TAB</sign><line>5</line></clef></attributes>" }
    concat "C" corpus-note append "</measure>" append
    corpus-xml dup >musicxml
    "<sign>TAB</sign>" swap subseq? swap drop
    { "<measure number=\"1\"><attributes><divisions>1</divisions>"
      "<key><fifths>0</fifths></key>"
      "<time><beats>4</beats><beat-type>4</beat-type></time>"
      "</attributes>" } concat
    "<note><pitch><step>E</step><alter>2</alter>" append
    "<octave>4</octave></pitch><duration>4</duration>" append
    "<voice>1</voice><type>whole</type></note></measure>" append
    corpus-xml voices-of first bars>> first events>> first
    pitch>> ratio>> 5/4 > ;

{ t t t } [ corpus-attributes-check ] unit-test

! a sparse second voice (absent from measure 1) and an
! incomplete second voice (half note in 4/4) are padded
! with spacers to the measure total
:: corpus-padding-check ( -- a b )
    { "<measure number=\"1\"><attributes><divisions>1</divisions>"
      "<time><beats>4</beats><beat-type>4</beat-type></time>"
      "</attributes>" } concat
    "C" corpus-note append "</measure>" append
    "<measure number=\"2\">" append "D" corpus-note append
    "<backup><duration>4</duration></backup>" append
    "<note><pitch><step>E</step><octave>3</octave></pitch>" append
    "<duration>4</duration><voice>2</voice>" append
    "<type>whole</type></note></measure>" append
    corpus-xml voices-of second bars>> first bar-total 1 =
    { "<measure number=\"1\"><attributes><divisions>1</divisions>"
      "<time><beats>4</beats><beat-type>4</beat-type></time>"
      "</attributes>" } concat
    "C" corpus-note append
    "<backup><duration>4</duration></backup>" append
    "<note><pitch><step>E</step><octave>3</octave></pitch>" append
    "<duration>2</duration><voice>2</voice>" append
    "<type>half</type></note></measure>" append
    corpus-xml voices-of second bars>> first bar-total 1 = ;

{ t t } [ corpus-padding-check ] unit-test

USING: music.notation.musicxml music.notation.percussion
       music.notation.sounding ;
{ { { 0 "kick" 1 } { 1 "snare" 1 } } }
[ [ kick q , snare q , ] voice 1array percussion-staff
  1array <score> >musicxml musicxml>notation-score
  >sounding ] unit-test
