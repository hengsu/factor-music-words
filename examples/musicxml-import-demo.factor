! MusicXML -> notation model import verification.
!
! 1. Turkish March full score (built exactly as in
!    turkish-march-full-notation.factor, without its file
!    output): score -> >musicxml -> musicxml>notation-score.
!    Sounding must match per voice (RH 801 = 771 + 30 events,
!    LH 623), the pitch step/semi spelling multiset must
!    match, and the LilyPond output must be identical.
! 2. A synthetic score exercising pickup, two voices, chord,
!    tie, triplet, repeat-volta, key/time/clef changes,
!    ottava, grace, spacer, dynamics, hairpin, slur,
!    fingering, text, fermata and header: sounding, mark
!    kinds and LilyPond must all match after the round-trip.
! 3. Hand-written external-style MusicXML (MuseScore-like:
!    divisions 480, default-x attributes, credit words,
!    harmony/print and an unknown element ignored, lyric read;
!    quarter-tone alter, forced accidental, beams, measure
!    rest, forward gap): parses to a PianoStaff score whose
!    LilyPond shows the preserved spelling and marks.
!
! Ratios are re-derived under the initial key's tonic with
! the triadic tuning table; MusicXML carries spelling only.
! See music/notation/from-musicxml/from-musicxml.factor for
! the full loss list.
!
! Run from the repo root:
!   factor -roots=$PWD examples/musicxml-import-demo.factor
USING: accessors arrays combinators io kernel locals make math
       music.notation music.notation.from-events
       music.notation.from-musicxml music.notation.lilypond
       music.notation.model music.notation.musicxml
       music.notation.pitches music.notation.sounding parser
       prettyprint sequences sorting vocabs.loader ;
IN: musicxml-import-demo

<< "examples/turkish-march.factor" run-file >>
USE: turkish-march

! --- shared comparison helpers ---

:: voices-of ( score -- voices )
    score staves>> [ dup staff-group? [ staves>> ] [ 1array ] if ]
    map concat [ voices>> ] map concat ;

:: verdict ( name ok? -- )
    name write ": " write ok? "MATCH" "MISMATCH" ? print ;

:: sounding-verdict ( name orig back -- )
    name
    orig voices-of [ >sounding >array ] map >array
    back voices-of [ >sounding >array ] map >array =
    verdict
    "  events per voice: " write
    back voices-of [ >sounding length ] map . ;

! --- 1. Turkish March full score ---

: rh-spelling ( midi bar -- letter alter ) sharp-spelling ;

:: lh-spelling ( midi bar -- letter alter )
    midi 12 mod 3 = [
        bar 32 >= bar 40 < and [ 1 1 ] [ 2 -1 ] if
    ] [ midi bar sharp-spelling ] if ;

: with-key-changes ( voices -- voices' )
    [ 24 a3 "major" key-change-at
      64 a3 "minor" key-change-at
      88 a3 "major" key-change-at ] map ;

: turkish ( -- score )
    rh [ rh-spelling ] a3 <event-config> event-bars>voices
    with-key-changes treble-staff
    lh [ lh-spelling ] a3 <event-config> event-bars>voices
    with-key-changes bass-staff 2array piano-staff 1array <score>
    a3 >>tonic "minor" >>mode { 2 4 } >>time 1/4 pickup
    "Rondo alla Turca" score-title
    "Wolfgang Amadeus Mozart" score-composer ;

:: spelling-multiset ( score -- seq )
    score voices-of [ bars>> [ events>> ] map concat ] map concat
    [ dup note-event?
      [ pitch>> [ step>> ] [ semi>> ] bi 2array 1array ]
      [ dup chord-event?
        [ heads>> [ pitch>> [ step>> ] [ semi>> ] bi 2array ] map ]
        [ drop { } ] if ] if ]
    map concat sort ;

:: turkish-check ( -- )
    turkish :> orig
    orig >musicxml musicxml>notation-score :> back
    "Turkish March sounding" orig back sounding-verdict
    "Turkish March spelling"
    orig spelling-multiset back spelling-multiset = verdict
    "Turkish March LilyPond"
    orig >lilypond back >lilypond = verdict
    "  header: " write back title>> write " / " write
    back composer>> print
    "  tonic/mode/time/partial: " write
    back tonic>> step>> . back mode>> write " " write
    back time>> . back partial>> . ;

! --- 2. synthetic ---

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

:: synthetic-check ( -- )
    synthetic :> orig
    orig >musicxml musicxml>notation-score :> back
    "Synthetic sounding" orig back sounding-verdict
    "Synthetic marks"
    orig mark-kinds back mark-kinds = verdict
    "Synthetic LilyPond"
    orig >lilypond back >lilypond = verdict
    "  header: " write back title>> write " / " write
    back composer>> write " / " write back opus>> print ;

! --- 3. external-style MusicXML ---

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
      "</alter><octave>4</octave></pitch>"
      "<duration>480</duration><voice>1</voice>"
      "<type>quarter</type><stem>up</stem><staff>1</staff>"
      "<notations><articulations><accent/></articulations>"
      "</notations><lyric><text>la</text></lyric></note>"
      "<note><pitch><step>C</step><alter>0.5</alter>"
      "<octave>5</octave></pitch><duration>240</duration>"
      "<voice>1</voice><type>eighth</type>"
      "<accidental>quarter-sharp</accidental><stem>up</stem>"
      "<staff>1</staff><beam number=\"1\">begin</beam></note>"
      "<note><pitch><step>D</step><octave>5</octave></pitch>"
      "<duration>240</duration><voice>1</voice>"
      "<type>eighth</type><stem>up</stem><staff>1</staff>"
      "<beam number=\"1\">end</beam></note>"
      "<note><pitch><step>G</step><octave>4</octave></pitch>"
      "<duration>480</duration><voice>1</voice>"
      "<type>quarter</type><accidental>natural</accidental>"
      "<stem>up</stem><staff>1</staff></note>"
      "<backup><duration>1440</duration></backup>"
      "<note><pitch><step>G</step><octave>2</octave></pitch>"
      "<duration>1440</duration><voice>2</voice>"
      "<type>half</type><dot/><staff>2</staff></note>"
      "<unknown-element foo=\"bar\"><nested>text</nested>"
      "</unknown-element></measure>"
      "<measure number=\"2\">"
      "<note><rest measure=\"yes\"/><duration>1440</duration>"
      "<voice>1</voice><staff>1</staff></note>"
      "<backup><duration>1440</duration></backup>"
      "<forward><duration>480</duration><voice>2</voice>"
      "<staff>2</staff></forward>"
      "<note><pitch><step>D</step><octave>3</octave></pitch>"
      "<duration>960</duration><voice>2</voice>"
      "<type>half</type><staff>2</staff></note>"
      "</measure></part></score-partwise>" } concat ;

:: external-check ( -- )
    external-xml musicxml>notation-score :> score
    "External parse"
    score title>> "External Title" =
    score staves>> first kind>> "PianoStaff" = and
    score tonic>> step>> 32 = and verdict
    score >lilypond print ;

turkish-check
synthetic-check
external-check
