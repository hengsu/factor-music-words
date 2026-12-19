USING: arrays kernel music.abc music.notation
       music.notation.abc music.notation.microtonal
       music.notation.model music.notation.pitches sequences
       strings tools.test ;
IN: music.notation.abc.tests

: one-voice-score ( voice -- score )
    1array treble-staff 1array <score> ;

! header from the score, L:1/8 lengths, barlines, final |]
{ "X:1\nM:4/4\nL:1/8\nV:1 clef=treble\nK:C\nV:1\nC2 D2 E2 F2 | G4 |]\n" }
[ [ c4 q , d4 , e4 , f4 , barline , g4 h , ] voice
  one-voice-score >abc ] unit-test

! title/composer only when set; minor key suffix
{ "X:1\nT:Test Tune\nC:Some One\nM:2/4\nL:1/8\nV:1 clef=treble\nK:Am\nV:1\nA2 |]\n" }
[ [ a4 q , ] voice one-voice-score
  a3 >>tonic "minor" >>mode { 2 4 } >>time
  "Test Tune" score-title "Some One" score-composer >abc ]
unit-test

! accidental state machine: key signature, bar memory, reset
{ "X:1\nM:4/4\nL:1/8\nV:1 clef=treble\nK:G\nV:1\nF2 =F2 ^F2 | F2 |]\n" }
[ [ fis4 q , f4 , fis4 , barline , fis4 q , ] voice
  one-voice-score g4 >>tonic >abc ] unit-test

{ { { { { 0 66 384 } { 384 65 384 } { 768 66 384 } }
      { { 0 66 384 } } } } }
[ [ fis4 q , f4 , fis4 , barline , fis4 q , ] voice
  one-voice-score g4 >>tonic >abc abc>score ] unit-test

! forced accidental prints even when the key already gives
! it; cautionary prints in parentheses
{ "X:1\nM:4/4\nL:1/8\nV:1 clef=treble\nK:G\nV:1\n^F2 (^F)2 |]\n" }
[ [ fis4 q forced-accidental ,
    fis4 cautionary-accidental , ] voice
  one-voice-score g4 >>tonic >abc ] unit-test

! double accidentals, octaves, durations against L:1/8
{ "X:1\nM:4/4\nL:1/8\nV:1 clef=treble\nK:C\nV:1\n^^C2 __G2 C,,2 c'2 =C8 D6 E3 F3/2 =G/2 |]\n" }
[ [ cisis4 q , geses4 , c2 , c6 , c4 w , d4 h. , e4 q. ,
    f4 e. , g4 s , ] voice one-voice-score >abc ] unit-test

! chord with a whole-chord tie, rests, spacer, grace, triplet;
! round trip: tie merges, grace is skipped by the importer,
! spacer advances the clock, triplet eighths are 128 ticks
{ "X:1\nM:4/4\nL:1/8\nV:1 clef=treble\nK:C\nV:1\n[CEG]2- [CEG]2 z x {D/2} E2 (3:2:3c d e |]\n" }
[ [ [ c4 , e4 , g4 , ] cmn-raw chord q tie ,
    [ c4 , e4 , g4 , ] cmn-raw chord q ,
    r e , spacer , d4 s grace , e4 q ,
    [ c5 e , d5 e , e5 e , ] cmn-raw triplet , ] voice
  one-voice-score >abc ] unit-test

{ { { { { 0 60 768 } { 0 64 768 } { 0 67 768 }
        { 1152 64 384 } { 1536 72 128 } { 1664 74 128 }
        { 1792 76 128 } } } } }
[ [ [ c4 , e4 , g4 , ] cmn-raw chord q tie ,
    [ c4 , e4 , g4 , ] cmn-raw chord q ,
    r e , spacer , d4 s grace , e4 q ,
    [ c5 e , d5 e , e5 e , ] cmn-raw triplet , ] voice
  one-voice-score >abc abc>score ] unit-test

! a tie on one chord head is written inside the chord
{ "X:1\nM:4/4\nL:1/8\nV:1 clef=treble\nK:C\nV:1\n[CE-G]2 [CEG]2 |]\n" }
[ [ [ c4 , e4 tie , g4 , ] cmn-raw chord q ,
    [ c4 , e4 , g4 , ] cmn-raw chord q , ] voice
  one-voice-score >abc ] unit-test

! volta repeat and plain repeat; the importer expands both
{ "X:1\nM:4/4\nL:1/8\nV:1 clef=treble\nK:C\nV:1\n|: C2 D2 | [1 E4 :| [2 F4 | |: G2 :|]\n" }
[ [ [ c4 q , d4 q , ] [ e4 h , ] [ f4 h , ] repeat-volta ,
    barline , [ g4 q , ] repeat-twice , ] voice
  one-voice-score >abc ] unit-test

{ { { { { 0 60 384 } { 384 62 384 } } { { 0 64 768 } }
      { { 0 60 384 } { 384 62 384 } } { { 0 65 768 } }
      { { 0 67 384 } } { { 0 67 384 } } } } }
[ [ [ c4 q , d4 q , ] [ e4 h , ] [ f4 h , ] repeat-volta ,
    barline , [ g4 q , ] repeat-twice , ] voice
  one-voice-score >abc abc>score ] unit-test

! a plain repeat played three times is written out
{ "X:1\nM:4/4\nL:1/8\nV:1 clef=treble\nK:C\nV:1\nC2 D2 | C2 D2 | C2 D2 |]\n" }
[ [ [ c4 q , d4 q , ] cmn-raw { { } { } { } }
    repeat-section boa , ] voice one-voice-score >abc ]
unit-test

! nested tuplets flatten to runs of equal combined scale
{ "X:1\nM:4/4\nL:1/8\nV:1 clef=treble\nK:C\nV:1\n(15:8:5C D E F G (3:2:1A |]\n" }
[ [ [ [ c4 e , d4 e , e4 e , f4 e , g4 e , ] cmn-raw
      quintuplet , a4 e , ] cmn-raw triplet , ] voice
  one-voice-score >abc ] unit-test

! two voices flatten to V:1/V:2; a key change declared in
! one voice is emitted in both, and pitches follow it
{ "X:1\nM:2/4\nL:1/8\nV:1 clef=treble\nV:2 clef=treble\nK:C\nV:1\nC2 | [K:A] c2 |]\nV:2\nC,2 | [K:A] =C,2 |]\n" }
[ [ c4 q , barline , a3 "major" key-change , cis5 q , ] voice
  [ c3 q , barline , c3 q , ] voice 2array treble-staff
  1array <score> { 2 4 } >>time >abc ] unit-test

{ { { { { 0 60 384 } } { { 0 73 384 } } }
    { { { 0 48 384 } } { { 0 48 384 } } } } }
[ [ c4 q , barline , a3 "major" key-change , cis5 q , ] voice
  [ c3 q , barline , c3 q , ] voice 2array treble-staff
  1array <score> { 2 4 } >>time >abc abc>score ] unit-test

! meter/clef changes and jump signs render inline; the
! importer ignores them, pitches and bars survive
{ "X:1\nM:4/4\nL:1/8\nV:1 clef=treble\nK:C\nV:1\nC2 | [V:1 clef=bass] [M:3/4] C,2 | !segno! D2 \"^Fine\" | E2 \"^D.C. al Fine\" |]\n" }
[ [ c4 q , barline , 3 4 time-change , "bass" clef-change ,
    c3 q , barline , segno , d4 q , fine , barline ,
    e4 q , dc-al-fine , ] voice one-voice-score >abc ]
unit-test

{ { { { { 0 60 384 } } { { 0 48 384 } } { { 0 62 384 } }
      { { 0 64 384 } } } } }
[ [ c4 q , barline , 3 4 time-change , "bass" clef-change ,
    c3 q , barline , segno , d4 q , fine , barline ,
    e4 q , dc-al-fine , ] voice one-voice-score
  >abc abc>score ] unit-test

! decorations, dynamics, slurs, text, fingering
{ "X:1\nM:4/4\nL:1/8\nV:1 clef=treble\nK:C\nV:1\n!mf!.(C2 )D2 \"^dolce\"E2 !f!!3!F2 |]\n" }
[ [ c4 q mf staccato slur-start , d4 q slur-end ,
    e4 q "dolce" text-above , f4 q forte 3 fingering , ]
  voice one-voice-score >abc ] unit-test

! an empty bar is a full-bar rest; a piano staff flattens
! to two voices with their clefs
{ "X:1\nM:4/4\nL:1/8\nV:1 clef=treble\nV:2 clef=bass\nK:C\nV:1\nC2 | z8 | D2 |]\nV:2\nz2 | z2 | z2 |]\n" }
[ [ c4 q , barline , barline , d4 q , ] voice 1array
  treble-staff
  [ r q , barline , r q , barline , r q , ] voice 1array
  bass-staff 2array piano-staff 1array <score> >abc ]
unit-test

! acciaccatura slash inside the grace braces
{ "X:1\nM:4/4\nL:1/8\nV:1 clef=treble\nK:Am\nV:1\n{/D/2} E2 |]\n" }
[ [ d4 s acciaccatura , e4 q , ] voice one-voice-score
  a3 >>tonic "minor" >>mode >abc ] unit-test

! a quarter-tone alter cannot be spelled in ABC: throw,
! do not round to a semitone
[ [ cih4 q , ] voice one-voice-score >abc ] must-fail

! ornament decorations
{ t }
[ [ b4 e prall , c5 e. mordent , d4 q turn , e4 q trill , ]
  voice one-voice-score >abc
  "!prall!" swap subseq? ] unit-test

! mid-bar clef and staff-change (target clef follows the
! voice) render as inline [V:n clef=..]
{ t t }
[ [ [ c5 q , "bass" clef-change , d5 q , 1 staff-change ,
      c3 q , barline , 0 staff-change , e5 q , ] voice
    1array treble-staff
    [ c3 q , barline , d3 q , ] voice 1array bass-staff
    2array piano-staff 1array <score> ] call >abc
  dup "[V:1 clef=bass]" swap subseq?
  swap "[V:1 clef=treble]" swap subseq? ] unit-test
[ [ c4 q , 5 staff-change , d4 q , ] voice 1array
  treble-staff 1array <score> >abc ] must-fail

! tempo marks: [Q:..] inline field and annotations
{ t t t }
[ [ c4 q 1/4 72 metronome , d4 ritardando ,
    e4 ritardando-end , f4 a-tempo , ] voice
  one-voice-score >abc
  dup "[Q:1/4=72]" swap subseq?
  swap dup "\"^rit.\"" swap subseq?
  swap "\"^a tempo\"" swap subseq? ] unit-test

! lyrics: one w: line per verse after the voice, hyphen
! joins, extender and blank skips, rest takes no syllable
{ t t }
[ [ c4 q "a-" lyric 2 "b-" lyric-verse , d4 "-men" lyric ,
    e4 "la_" lyric , f4 , barline , g4 h "end" lyric ,
    r h , ] voice one-voice-score >abc
  dup "w: a-men la _ end" swap subseq?
  swap "w: b-" swap subseq? ]
unit-test

! w: tokens mirror textual repeat expansion (plain
! repeat of three playings is written out)
{ t }
[ [ [ c4 q "la" lyric , d4 "la" lyric , ] cmn-raw
    { { } { } { } } repeat-section boa , ] voice
  one-voice-score >abc
  "w: la la la la la la" swap subseq? ]
unit-test

! transposing staff: written pitch/key, transpose= on the
! V: header line; other voices unaffected
{ "X:1\nM:4/4\nL:1/8\nV:1 clef=treble transpose=-2\nV:2 clef=treble\nK:D\nV:1\nd2 f2 |]\nV:2\n=C2 |]\n" }
[ [ d5 q , fis5 , ] voice 1array treble-staff
  b-flat-transposition transposing
  [ c4 q , ] voice 1array treble-staff 2array <score>
  d4 >>tonic >abc ] unit-test

! half-integer chromatic interval cannot be spelled
[ [ c4 q , ] voice 1array treble-staff
  0 1/2 35/34 interval boa transposing 1array <score>
  >abc ] must-fail

! subtitle as second T: line, part name on the V: line
{ t t }
[ [ c4 w , ] voice 1array treble-staff "Flute" named
  1array <score> "Suite" score-title "Flute" score-subtitle
  >abc
  [ "T:Suite\nT:Flute" swap subseq? ]
  [ "name=\"Flute\"" swap subseq? ] bi ] unit-test

! ensemble grouping is lost in ABC (documented); voices
! and part names survive, the group name is not a voice name
{ t t t }
[ [ c4 w , ] voice 1array treble-staff "Flute" named
  [ e4 w , ] voice 1array treble-staff "Oboe" named
  2array bracket-group "Winds" named 1array <score> >abc
  [ "name=\"Flute\"" swap subseq? ]
  [ "name=\"Oboe\"" swap subseq? ]
  [ "Winds" swap subseq? not ] tri ] unit-test

! rehearsal marks as [P:label], automatic counted per
! voice; the importer skips them, notes survive
{ t t t }
[ [ c4 q rehearsal , d4 q rehearsal ,
    e4 q 12 rehearsal-mark , f4 q , ] voice
  one-voice-score >abc
  dup "[P:A] C2" swap subseq?
  swap dup "[P:B] D2" swap subseq?
  swap "[P:12] E2" swap subseq? ] unit-test

{ 4 }
[ [ c4 q rehearsal , d4 q , e4 q , f4 q , ] voice
  one-voice-score >abc abc>score
  first first length ] unit-test

! parenthesized accidental prints like cautionary (the
! distinction is lost); notehead changes are dropped
{ t t }
[ [ fis4 q parenthesized-accidental , g4 q "x" notehead , ]
  voice one-voice-score >abc
  dup "(^F)2" swap subseq?
  swap "G2" swap subseq? ] unit-test

USING: music.notation.percussion ;
{ t } [ [ kick q , ] voice 1array percussion-staff
        1array <score> >abc "kick" swap subseq? ]
    unit-test
