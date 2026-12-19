USING: accessors arrays combinators kernel make music.musicxml
       music.notation music.notation.model
       music.notation.microtonal music.notation.musicxml
       music.notation.pitches
       sequences splitting tools.test ;
IN: music.notation.musicxml.tests

: one-voice-score ( voice -- score )
    1array treble-staff 1array <score> ;

: xml-of ( quot -- xml ) voice one-voice-score >musicxml ; inline

: contains? ( xml fragment -- ? ) swap subseq? ;

! header, divisions, key, time, clef
{ t t t t }
[ [ c4 q , ] xml-of
  dup "<?xml version=\"1.0\"" contains?
  swap dup "<divisions>1920</divisions>" contains?
  swap dup "<fifths>0</fifths>" contains?
  swap "<sign>G</sign><line>2</line>" contains? ]
unit-test

! double sharp and double flat spelling with accidentals
{ t t t t }
[ [ cisis4 q , geses4 q , ] xml-of
  dup "<step>C</step><alter>2</alter>" contains?
  swap dup "<accidental>double-sharp</accidental>" contains?
  swap dup "<step>G</step><alter>-2</alter>" contains?
  swap "<accidental>flat-flat</accidental>" contains? ]
unit-test

! dotted duration: type, dot, units
{ t t }
[ [ c4 e. , ] xml-of
  dup "<duration>1440</duration>" contains?
  swap "<type>eighth</type><dot/>" contains? ]
unit-test

! chord notes share duration, later heads carry <chord/>
{ t }
[ [ [ c4 , e4 , g4 , ] cmn-raw chord q , ] xml-of
  "<chord/><pitch><step>E</step>" contains? ]
unit-test

! backup amount is the measure length in divisions
{ t }
[ [ c4 q , d4 q , ] voice [ e3 h , ] voice 2array
  treble-staff 1array <score> >musicxml
  "<backup><duration>3840</duration></backup>" contains? ]
unit-test

! key fifths from tonic and mode: A minor 0, G major 1, D dorian 0
{ t t t }
[ [ a4 q , ] voice one-voice-score
  a3 >>tonic "minor" >>mode >musicxml
  "<fifths>0</fifths><mode>minor</mode>" contains?
  [ g4 q , ] voice one-voice-score g4 >>tonic >musicxml
  "<fifths>1</fifths>" contains?
  [ d4 q , ] voice one-voice-score
  d4 >>tonic "dorian" >>mode >musicxml
  "<fifths>0</fifths><mode>dorian</mode>" contains? ]
unit-test

! piano grand staff: one part, two staves, numbered clefs
{ t t t f }
[ [ c5 q , ] voice 1array treble-staff
  [ c3 q , ] voice 1array bass-staff
  2array piano-staff 1array <score> >musicxml
  dup "<part-name>Piano</part-name>" contains?
  swap dup "<staves>2</staves>" contains?
  swap dup "<clef number=\"2\"><sign>F</sign>" contains?
  swap "<part id=\"P2\"" contains? ]
unit-test

! spacer rest is invisible but timed; grace has no duration
{ t t }
[ [ c4 q , d4 s grace , spacer , e4 q , ] xml-of
  dup "<note print-object=\"no\"><rest/>" contains?
  swap "<grace/><pitch><step>D</step>" contains? ]
unit-test

! ottava writes the displayed pitch plus octave-shift
{ t t }
[ [ c6 q ottava-up , d6 q , c5 q ottava-end , ] xml-of
  dup "<octave-shift type=\"up\" size=\"8\"/>" contains?
  swap "<step>C</step><octave>5</octave>" contains? ]
unit-test

! dynamics, articulation, slur, fingering, fermata
{ t t t t t }
[ [ c4 q mf slur-start staccato , d4 q slur-end fermata
    3 fingering , ] xml-of
  dup "<dynamics><mf/></dynamics>" contains?
  swap dup "<articulations><staccato/></articulations>" contains?
  swap dup "<slur type=\"start\" number=\"1\"/>" contains?
  swap dup "<fingering>3</fingering>" contains?
  swap "<fermata/>" contains? ]
unit-test

! accidental memory within a bar, against the key signature
{ t t }
[ [ fis4 q , f4 q , fis4 q , ] voice one-voice-score
  g4 >>tonic >musicxml
  dup "<accidental>natural</accidental>" contains?
  swap "<accidental>sharp</accidental>" contains? ]
unit-test

! cautionary accidental attributes
{ t }
[ [ fis4 q cautionary-accidental , ] xml-of
  "<accidental cautionary=\"yes\">sharp</accidental>"
  contains? ]
unit-test

! repeat-volta barlines: forward, endings, backward
{ t t t t }
[ [ [ a4 q , b4 q , ] [ c5 h , ] [ d5 h , ] repeat-volta , ]
  xml-of
  dup "<repeat direction=\"forward\"/>" contains?
  swap dup "<ending number=\"1\" type=\"start\"/>" contains?
  swap dup "<ending number=\"1\" type=\"stop\"/>" contains?
  swap "<repeat direction=\"backward\"/>" contains? ]
unit-test

! plain repeat count over two carries times
{ t }
[ [ [ c4 q , ] cmn-raw { { } { } { } } repeat-section boa , ]
  xml-of
  "<repeat direction=\"backward\" times=\"3\"/>" contains? ]
unit-test

! text escaping in part names
{ t }
[ [ c4 q , ] voice 1array treble-staff 1array
  "A&B" swap make-staff-group 1array <score> >musicxml
  "<part-name>A&amp;B</part-name>" contains? ]
unit-test

! round-trip: tie merges and chord heads share an onset
{ { { { { 0 60 768 } { 768 64 768 } { 768 67 768 } } } } }
[ [ c4 q tie , c4 q , [ e4 , g4 , ] cmn-raw chord h , ]
  xml-of musicxml>score ]
unit-test

! round-trip: triplet durations scale to 128 ticks
{ { { { { 0 72 128 } { 128 74 128 } { 256 76 128 }
          { 384 67 384 } } } } }
[ [ [ c5 e , d5 e , e5 e , ] cmn-raw triplet , g4 q , ]
  xml-of musicxml>score ]
unit-test

! round-trip loss, documented: the importer does not expand
! repeats, so body and endings arrive in sequence
{ { { { { 0 69 384 } { 384 71 384 } }
      { { 0 72 768 } }
      { { 0 74 768 } } } } }
[ [ [ a4 q , b4 q , ] [ c5 h , ] [ d5 h , ] repeat-volta , ]
  xml-of musicxml>score ]
unit-test

! key change mid-score: attributes/key in the measure, and
! accidental display follows the new signature (cis/fis print
! no accidental in A major, c/f naturals do)
{ t t t t }
[ [ a4 q , cis5 q , barline , a3 "major" key-change ,
    cis5 q , fis5 q , c5 q , f5 q , ] voice one-voice-score
  a3 >>tonic "minor" >>mode >musicxml
  dup "<attributes><key><fifths>3</fifths><mode>major</mode></key></attributes>"
  contains?
  swap dup "<step>C</step><alter>1</alter><octave>5</octave></pitch><duration>1920</duration><voice>1</voice><type>quarter</type><staff>1</staff>"
  contains?
  swap dup "<accidental>natural</accidental>" contains?
  swap "<accidental>sharp</accidental>" contains? ]
unit-test

! forced and cautionary accidentals still print after a
! key change that makes them diatonic
{ t t }
[ [ a3 "major" key-change , cis5 q forced-accidental ,
    fis5 q cautionary-accidental , ] voice one-voice-score
  a3 >>tonic "minor" >>mode >musicxml
  dup "<accidental>sharp</accidental>" contains?
  swap "<accidental cautionary=\"yes\">sharp</accidental>"
  contains? ]
unit-test

! meter and clef change: one attributes element carrying
! key, time and clef in schema order
{ t }
[ [ c4 q , barline , a3 "major" key-change , 3 4 time-change ,
    "bass" clef-change , c3 q , ] voice one-voice-score
  a3 >>tonic "minor" >>mode >musicxml
  "<attributes><key><fifths>3</fifths><mode>major</mode></key><time><beats>3</beats><beat-type>4</beat-type></time><clef><sign>F</sign><line>4</line></clef></attributes>"
  contains? ] unit-test

! a repeated change equal to the state in force emits no
! second attributes element
{ t t }
[ [ c4 q , barline , 3 4 time-change , c4 q ,
    barline , 3 4 time-change , "treble" clef-change , c4 q , ]
  voice one-voice-score >musicxml
  dup "<measure number=\"2\"><attributes><time><beats>3</beats>"
  contains?
  swap "<measure number=\"3\"><note>" contains? ] unit-test

! a change at bar 0 folds into the initial attributes
{ t f }
[ [ 3 4 time-change , "bass" clef-change , c3 q , ]
  voice one-voice-score >musicxml
  dup "<time><beats>3</beats><beat-type>4</beat-type></time><clef><sign>F</sign>"
  contains?
  swap "<beats>4</beats>" contains? ] unit-test

! piano part: clef change is numbered for its staff only,
! meter change is part-wide
{ t f }
[ [ c4 q , barline , "bass" clef-change , 3 4 time-change ,
    c3 q , ] voice 1array treble-staff
  [ c3 q , barline , 3 4 time-change , c3 q , ] voice
  1array bass-staff 2array piano-staff 1array <score>
  >musicxml
  dup "<attributes><time><beats>3</beats><beat-type>4</beat-type></time><clef number=\"1\"><sign>F</sign><line>4</line></clef></attributes>"
  contains?
  swap "<beat-type>4</beat-type></time><clef number=\"2\">"
  contains? ] unit-test

! conflicting meter/clef declarations in a part are errors
[ [ c4 q , barline , 3 4 time-change , c4 q , ] voice
  [ c3 h , barline , 2 4 time-change , c3 h , ] voice
  2array treble-staff 1array <score> >musicxml ] must-fail
[ [ c4 q , barline , "bass" clef-change , c3 q , ] voice
  [ c3 h , barline , "tenor" clef-change , c3 h , ] voice
  2array treble-staff 1array <score> >musicxml ] must-fail

! score header: work-number/title, movement-title,
! creator, all escaped; unset emits none of them
{ t t t t }
[ [ c4 q , ] voice one-voice-score
  "T & <x>" score-title "M & C" score-composer
  "K. 331" score-opus >musicxml
  dup "<work><work-number>K. 331</work-number><work-title>T &amp; &lt;x&gt;</work-title></work>"
  contains?
  swap dup "<movement-title>T &amp; &lt;x&gt;</movement-title>"
  contains?
  swap dup "<identification><creator type=\"composer\">M &amp; C</creator><encoding>"
  contains?
  swap "<work>" contains? ] unit-test

{ f f }
[ [ c4 q , ] xml-of
  dup "<work>" contains?
  swap "<movement-title>" contains? ] unit-test

! meter is score-wide across parts: declared in one part
! only, it is written into both (the C3 note identifies
! part 2's measure 2); conflicting declarations in
! different parts are an error
{ t }
[ [ c4 q , barline , 3 4 time-change , c4 q , ] voice
  1array treble-staff 1array
  [ c3 q , barline , c3 q , ] voice 1array bass-staff
  1array append <score> >musicxml
  "<measure number=\"2\"><attributes><time><beats>3</beats><beat-type>4</beat-type></time></attributes><note><pitch><step>C</step><octave>3</octave>"
  contains? ] unit-test

[ [ c4 q , barline , 3 4 time-change , c4 q , ] voice
  1array treble-staff 1array
  [ c3 q , barline , 2 4 time-change , c3 q , ] voice
  1array bass-staff 1array append <score> >musicxml ]
must-fail

! text marks become direction/words with placement, escaped
{ t t f }
[ [ c4 q "dolce" text-above , d4 q "a & <tempo>" text-below , ]
  xml-of
  dup "<direction placement=\"above\"><direction-type><words>dolce</words>"
  contains?
  swap dup "<direction placement=\"below\"><direction-type><words>a &amp; &lt;tempo&gt;</words>"
  contains?
  swap "<words>a & <tempo></words>" contains? ]
unit-test

! jump signs: segno/coda direction-types at the left
! edge, words plus sound at the right edge
{ t t t t t t }
[ [ c4 q , fine , barline , segno , d4 q , to-coda ,
    barline , e4 q , ds-al-coda , barline , coda , f4 q , ]
  xml-of
  dup "<words>Fine</words></direction-type><sound fine=\"fine\"/>" contains?
  swap dup "<segno/></direction-type><sound segno=\"segno\"/>" contains?
  swap dup "<words>To Coda</words></direction-type><sound tocoda=\"coda\"/>" contains?
  swap dup "<words>D.S. al Coda</words></direction-type><sound dalsegno=\"segno\"/>" contains?
  swap dup "<coda/></direction-type><sound coda=\"coda\"/>" contains?
  swap "<sound dacapo=" contains? not ] unit-test

{ t }
[ [ c4 q , to-coda , barline , d4 q , dc-al-coda ,
    barline , coda , e4 q , ] xml-of
  "<words>D.C. al Coda</words></direction-type><sound dacapo=\"yes\"/>"
  contains? ] unit-test

! a sign declared in both voices of a part emits once
{ 2 }
[ [ c4 q , fine , barline , d4 q , ] voice
  [ c3 h , fine , barline , d3 h , ] voice
  2array treble-staff 1array <score> >musicxml
  "<words>Fine</words>" split-subseq length ] unit-test

! quarter-tone alters: decimal <alter> and the MusicXML
! quarter-sharp / three-quarters-flat accidental names;
! integer alters stay integer ("1", not "1.0")
{ t t t t t }
[ [ cih4 q , ceseh4 , cis4 , ] xml-of
  dup "<step>C</step><alter>0.5</alter>" contains?
  swap dup "<accidental>quarter-sharp</accidental>" contains?
  swap dup "<alter>-1.5</alter>" contains?
  swap dup "<accidental>three-quarters-flat</accidental>"
  contains?
  swap "<alter>1</alter>" contains? ] unit-test

! ornament marks: prall is inverted-mordent; arpeggiate
{ t t t t t }
[ [ b4 e prall , c5 e. mordent , d4 q turn , e4 q trill ,
    [ c4 , e4 , g4 , ] cmn-raw chord w arpeggio fermata , ]
  xml-of
  dup "<ornaments><inverted-mordent/></ornaments>" contains?
  swap dup "<ornaments><mordent/></ornaments>" contains?
  swap dup "<ornaments><turn/></ornaments>" contains?
  swap dup "<ornaments><trill-mark/></ornaments>" contains?
  swap "<arpeggiate/>" contains? ] unit-test

! mid-bar clef: attributes at the position, numbered for
! the current staff; cross-staff notes carry their staff
{ t t t }
[ [ [ c5 q , "bass" clef-change , d5 q , 1 staff-change ,
      c3 q , barline , 0 staff-change , e5 q , ] voice
    1array treble-staff
    [ c3 q , barline , d3 q , ] voice 1array bass-staff
    2array piano-staff 1array <score> ] call >musicxml
  dup "<clef number=\"1\"><sign>F</sign>" contains?
  swap dup "<staff>2</staff>" contains?
  swap "<staves>2</staves>" contains? ] unit-test
[ [ c4 q , 5 staff-change , d4 q , ] voice 1array
  treble-staff 1array <score> >musicxml ] must-fail

! tempo directions: metronome + sound, rit. words, span
! end empty words with sound target, a tempo words
{ t t t t t }
[ [ c4 q 1/4 72 metronome , d4 60 ritardando-start ,
    e4 ritardando-end , f4 a-tempo , ] voice
  one-voice-score >musicxml
  dup "<metronome><beat-unit>quarter</beat-unit><per-minute>72</per-minute></metronome>" contains?
  swap dup "<sound tempo=\"72\"/>" contains?
  swap dup "<words>rit.</words>" contains?
  swap dup "<words/><" contains?
  swap "<sound tempo=\"60\"/>" contains? ] unit-test

! lyrics: lyric elements in verse order with syllabic and
! extend; a chord's syllable rides on the first head only
{ t t t t }
[ [ c4 q "a-" lyric 2 "b" lyric-verse , d4 "-men_" lyric ,
    [ e4 , g4 , ] cmn-raw chord h "chord" lyric , ] voice
  one-voice-score >musicxml
  dup "<lyric number=\"1\"><syllabic>begin</syllabic><text>a</text></lyric><lyric number=\"2\"><syllabic>single</syllabic><text>b</text></lyric>"
  contains?
  swap dup "<syllabic>end</syllabic><text>men</text><extend/>"
  contains?
  swap dup "<text>chord</text></lyric></note><note><chord/>"
  contains?
  swap "</lyric></note><barline" contains? not ]
unit-test

! transposing staff: written pitch/key, transpose element
! in first-measure attributes after the clef
{ t t t }
[ [ d5 q , ] voice 1array treble-staff
  b-flat-transposition transposing 1array <score>
  d4 >>tonic >musicxml
  dup "<fifths>2</fifths>" contains?
  swap dup "<step>D</step>" contains?
  swap "<transpose><diatonic>-1</diatonic><chromatic>-2</chromatic></transpose>"
  contains? ] unit-test

! octave-spanning interval splits out octave-change
{ t }
[ [ c4 q , ] voice 1array treble-staff
  b-flat-tenor-transposition transposing 1array <score>
  >musicxml
  "<transpose><diatonic>-1</diatonic><chromatic>-2</chromatic><octave-change>-1</octave-change></transpose>"
  contains? ] unit-test

! staves of one part transposing differently are numbered
{ t t }
[ [ c5 q , ] voice 1array treble-staff
  b-flat-transposition transposing
  [ c3 q , ] voice 1array bass-staff
  f-transposition transposing
  2array piano-staff 1array <score> >musicxml
  dup "<transpose number=\"1\"><diatonic>-1</diatonic>"
  contains?
  swap "<transpose number=\"2\"><diatonic>-4</diatonic><chromatic>-7</chromatic></transpose>"
  contains? ] unit-test

! group declaration reaches every staff of the part
{ t }
[ [ c5 q , ] voice 1array treble-staff
  [ c3 q , ] voice 1array bass-staff
  2array piano-staff e-flat-alto-transposition transposing
  1array <score> >musicxml
  "<transpose number=\"2\"><diatonic>-5</diatonic><chromatic>-9</chromatic></transpose>"
  contains? ] unit-test

! half-integer chromatic interval cannot be spelled
[ [ c4 q , ] voice 1array treble-staff
  0 1/2 35/34 interval boa transposing 1array <score>
  >musicxml ] must-fail

! part name becomes part-name
{ t }
[ [ c4 w , ] voice 1array treble-staff "Flute" named
  1array <score> >musicxml
  "<part-name>Flute</part-name>" contains? ] unit-test

! string technique: technical bow marks, pizz./arco directions
{ t t t t }
[ [ g4 q down-bow , a4 q up-bow , b4 q pizzicato ,
    c5 q arco , ] voice one-voice-score >musicxml
  { [ "<technical><down-bow/></technical>" contains? ]
  [ "<technical><up-bow/></technical>" contains? ]
  [ "<words>pizz.</words>" contains? ]
  [ "<sound pizzicato=\"no\"/>" contains? ] } cleave ] unit-test

! cue notes carry the MusicXML cue element
{ t }
[ [ e4 q cue , c4 q , ] voice one-voice-score >musicxml
  "<note><cue/><pitch>" contains? ] unit-test

! ensemble grouping: parts stay separate under part-group;
! a piano group inside stays one two-staff part
{ t t t t t t }
[ [ c4 q , ] voice 1array treble-staff "Vn1" named
  [ e4 q , ] voice 1array treble-staff "Vn2" named
  2array bracket-group "Strings" named
  [ c4 q , ] voice 1array treble-staff
  [ c3 q , ] voice 1array bass-staff 2array piano-staff
  2array bracket-group 1array <score> >musicxml
  dup "<part-group type=\"start\" number=\"1\">" contains?
  swap dup "<group-name>Strings</group-name>" contains?
  swap dup "<group-symbol>bracket</group-symbol>" contains?
  swap dup "<group-barline>yes</group-barline>" contains?
  swap dup "<part id=\"P3\">" contains?
  swap "<part id=\"P4\">" contains? not ] unit-test

! choir grouping writes group-barline no; f delimiter none
{ t t }
[ [ c4 q , ] voice 1array treble-staff
  [ e4 q , ] voice 1array treble-staff
  2array f f make-ensemble-group 1array <score> >musicxml
  dup "<group-symbol>none</group-symbol>" contains?
  swap "<group-barline>no</group-barline>" contains? ]
unit-test

! rehearsal directions: automatic letters counted per
! voice, explicit letter and number labels
{ t t t t }
[ [ c4 q rehearsal , d4 q rehearsal ,
    e4 q "B" rehearsal-mark , f4 q 12 rehearsal-mark , ]
  xml-of
  dup "<rehearsal>A</rehearsal>" contains?
  swap dup "<rehearsal>B</rehearsal>" contains?
  swap dup "<rehearsal>12</rehearsal>" contains?
  swap "<direction placement=\"above\"><direction-type><rehearsal>A</rehearsal>"
  contains? ] unit-test

! parenthesized accidental: parentheses attribute,
! distinct from and combining with cautionary; it
! forces the accidental to print in a sharp key
{ t t t }
[ [ fis4 q parenthesized-accidental , ] xml-of
  "<accidental parentheses=\"yes\">sharp</accidental>"
  contains?
  [ fis4 q cautionary-accidental
      parenthesized-accidental , ] xml-of
  "<accidental cautionary=\"yes\" parentheses=\"yes\">sharp</accidental>"
  contains?
  [ fis4 q parenthesized-accidental , ] voice
  one-voice-score g4 >>tonic >musicxml
  "<accidental parentheses=\"yes\">sharp</accidental>"
  contains? ] unit-test

! notehead elements: x, diamond, normal, and harmonic
! as diamond plus technical/harmonic
{ t t t t t }
[ [ c4 q "x" notehead , d4 q "diamond" notehead ,
    e4 q "normal" notehead , f4 q "harmonic" notehead , ]
  xml-of
  dup "<notehead>x</notehead>" contains?
  swap dup "<notehead>diamond</notehead>" contains?
  swap dup "<notehead>normal</notehead>" contains?
  swap dup "<harmonic><natural/></harmonic>" contains?
  swap "<technical>" contains? ] unit-test

! group-name already carries the section name
{ t }
[ [ c4 w , ] voice 1array treble-staff "Vn1" named
  [ e4 w , ] voice 1array treble-staff "Vn2" named
  2array bracket-group "Strings" named 1array <score>
  >musicxml "<group-name>Strings</group-name>" contains? ]
unit-test

! --- corpus hardening (2026-12-15) ---
! a nonstandard duration exports as tied standard pieces
! (note) or sequential rests, instead of throwing
{ t t t }
[ [ c4 5/8 dur , ] xml-of
  dup "<type>half</type>" contains?
  swap dup "<type>eighth</type>" contains?
  swap "<tie type=\"start\"/>" contains? ] unit-test
{ t }
[ [ r 5/8 dur , ] xml-of "<rest/>" contains? ] unit-test

! voices with unequal bar counts in one part export
! (padding segment), and french/tab clefs have signs
{ t t t }
[ [ c4 q , barline , d4 q , ] voice
  [ e4 q , ] voice 2array treble-staff 1array <score>
  >musicxml "<measure number=\"2\">" contains?
  [ c4 q , ] voice 1array "french" swap make-staff 1array <score>
  >musicxml "<sign>G</sign><line>1</line>" contains?
  [ c4 q , ] voice 1array "tab" swap make-staff 1array <score>
  >musicxml "<sign>TAB</sign><line>5</line>" contains? ]
unit-test

USING: music.notation.percussion ;
{ t } [ [ kick q , snare q drum-roll , ] voice 1array
        percussion-staff 1array <score> >musicxml
        "<unpitched>" contains? ] unit-test
{ t } [ [ kick q , ] voice 1array percussion-staff
        1array <score> >musicxml
        "<midi-unpitched>36</midi-unpitched>" contains? ]
    unit-test
