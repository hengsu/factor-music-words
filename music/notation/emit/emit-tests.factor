USING: accessors arrays combinators eval kernel locals make math
       music.notation music.notation.emit
       music.notation.lilypond music.notation.microtonal
       music.notation.model music.notation.pitches
       music.notation.sounding music.notation.tuning
       sequences sorting tools.test vocabs words ;
IN: music.notation.emit.tests

: contains? ( seq sub -- ? ) swap subseq? ;

! Evaluate an emitted program and call its score word.
:: run-emitted ( string -- score )
    string ( -- ) eval
    "score" "emitted-score" lookup-word execute( -- score ) ;

:: run-voice ( string -- voice )
    string ( -- voice ) eval ;

DEFER: event-pitches

:: event-pitches ( event -- pitches )
    {
        { [ event note-event? ] [ event pitch>> 1array ] }
        { [ event chord-event? ]
          [ event heads>> [ pitch>> ] map ] }
        { [ event tuplet-group? ]
          [ event events>> [ event-pitches ] map concat ] }
        { [ event repeat-section? ]
          [ event body>> [ event-pitches ] map concat
            event alternatives>> concat
            [ event-pitches ] map concat append ] }
        [ { } ]
    } cond ;

: score-spelling ( score -- triples )
    score-voices [ bars>> [ events>> ] map concat ] map concat
    [ event-pitches ] map concat
    [ { [ step>> ] [ semi>> ] [ ratio>> ] } cleave 3array ]
    map sort ;

! Duration inheritance: the first quarter and the repeated
! eighth are omitted; barlines break lines.
{ "[ c4 mf , e4 , g4 h , barline ,\n  a4 q , ] voice" }
[ [ c4 q mf , e4 , g4 h , barline , a4 q , ] voice
  voice>factor-quotation ] unit-test

! Durations without a letter word use dur.
{ "[ c4 1/32 dur , d4 , e4 q , ] voice" }
[ [ c4 1/32 dur , d4 , e4 q , ] voice
  voice>factor-quotation ] unit-test

! A comma deviation from the table is comma-up.
{ "[ d4 comma-up , e4 , ] voice" }
[ [ d4 comma-up q , e4 , ] voice
  voice>factor-quotation ] unit-test

! A ratio that is no comma power from the table, and a
! spelling outside the table, emit explicit construction.
{ t t }
[ [ 28 0 7/4 pitch boa q , ] voice voice>factor-quotation
  "28 0 7/4 pitch boa" contains? 
  [ 28 3 6/5 pitch boa q , ] voice voice>factor-quotation
  "28 3 6/5 pitch boa" contains? ] unit-test

! Repeat shapes pick their authoring words.
{ t t t t }
[ [ [ c4 q , ] repeat-twice , ] voice
  voice>factor-quotation "repeat-twice" contains?
  [ [ c4 q , ] 3 repeat-times , ] voice
  voice>factor-quotation "3 repeat-times" contains?
  [ [ c4 q , ] [ d4 q , ] [ e4 q , ] repeat-volta , ] voice
  voice>factor-quotation "repeat-volta" contains?
  [ [ c4 q , ] { [ d4 q , ] [ e4 q , ] [ f4 q , ] }
    repeat-endings , ] voice
  voice>factor-quotation "repeat-endings" contains? ] unit-test

! A tail jump sign alone in a later bar applies with
! jump-marker-at, and reads back onto the same bar.
{ t { { } { "fine" } { } } }
[| | [ c4 q , barline , barline , d4 q , ] voice
  1 "fine" jump-marker-at :> original
  original voice>factor-quotation :> text
  text "jump-marker-at" contains?
  text run-voice bars>> [ bar-jump-markers ] map ] unit-test

! Empty voices: no bars is explicit construction, one
! empty bar is the empty quotation.
{ "{ } f voice-part boa" "[ ] voice" }
[ { } f voice-part boa voice>factor-quotation
  [ ] voice voice>factor-quotation ] unit-test

! Unknown marks and unknown tuning names throw rather
! than emit an approximation.
[ [ c4 q , ] voice clone
  dup bars>> first events>> first clone
  "bogus" <mark> 1array >>marks
  0 swap bars>> first events>> set-nth
  voice>factor-quotation ] must-fail

[ { } <score> "pythagorean" >>tuning-name
  score>factor-program ] must-fail

! Registered tables beyond triadic/fifth-chain emit by
! name through the registry.
{ t }
[ { } <score> "meantone" >>tuning-name score>factor-program
  "meantone-tuning" contains? ] unit-test

{ t }
[ { } <score> "septimal" >>tuning-name score>factor-program
  "septimal-tuning" contains? ] unit-test

! The synthetic round-trip: voices, chords, tuplets,
! repeats, context changes, marks, grace, jumps, header,
! microtonal spelling. Sounding, spelling and LilyPond
! match, and re-emission is byte-identical.
:: synthetic ( -- score )
    [ a4 q mf slur-start , b4 e , cis5 , d5 q slur-end ,
      barline , a3 "major" key-change , 3 4 time-change ,
      e5 q. "dolce" text-above 3 fingering ,
      [ f5 e , e5 , d5 , ] cmn-raw triplet ,
      barline , "bass" clef-change ,
      [ a4 q , barline , b4 q , ]
      [ cis5 h , ] [ d5 h , ] repeat-volta ,
      barline , segno , e5 q cresc-start , f5 forte ,
      fine , barline , g5 q ottava-up , a5 , g5 ottava-end ,
      dc-al-fine , ] voice stem-up 1array treble-staff
    [ [ a3 , cis4 tie , e4 , ] cmn-raw chord h pedal-start ,
      [ a3 , cis4 , e4 , ] cmn-raw chord pedal-end ,
      barline , r q , spacer , cih4 q grace , d4 q ,
      barline , a2 w , ] voice stem-down 1array bass-staff
    2array piano-staff 1array <score>
    a3 >>tonic "minor" >>mode { 2 4 } >>time 1/4 pickup
    "Test \"Piece\"" score-title "Composer" score-composer
    "Op. 1" score-opus ;

{ t t t t }
[| | synthetic :> original
  original score>factor-program :> program
  program run-emitted :> rebuilt
  original >sounding rebuilt >sounding =
  original score-spelling rebuilt score-spelling =
  original >lilypond rebuilt >lilypond =
  rebuilt score>factor-program program = ] unit-test

! A fifth-chain score keeps its tuning context.
{ t t }
[| | [ d4 q , a4 , ] voice 1array treble-staff 1array <score>
  "fifth-chain" >>tuning-name :> original
  original score>factor-program :> program
  program "fifth-chain-tuning" contains?
  program run-emitted >sounding original >sounding = ]
unit-test

! Ornament and arpeggio marks emit as modifier words.
{ t t }
[| | [ b4 e prall , c5 e. mordent ,
       [ c4 , e4 , g4 , ] cmn-raw chord w arpeggio fermata , ]
  voice 1array treble-staff 1array <score> :> original
  original score>factor-program :> program
  program "prall" contains?
  program run-emitted >lilypond original >lilypond = ]
unit-test

! Factored emission: a repeated eight-eighth pattern,
! shared across both voices, becomes one phrase-1
! definition spliced in with %. Occurrences follow
! different preceding durations (half notes, barlines)
! and the last is followed by an eighth whose duration
! is inherited across the call. Sounding, spelling and
! LilyPond match, factored re-emission is byte-identical,
! and the program is shorter than plain.
:: factored-synthetic ( -- score )
    [ c4 e , d4 , e4 , g4 , a4 , g4 , e4 , d4 , barline ,
      a4 h , barline ,
      c4 e , d4 , e4 , g4 , a4 , g4 , e4 , d4 , barline ,
      b4 h , barline ,
      c4 e , d4 , e4 , g4 , a4 , g4 , e4 , d4 , barline ,
      a4 h , barline ,
      c4 e , d4 , e4 , g4 , a4 , g4 , e4 , d4 , e4 , ]
    voice 1array treble-staff
    [ c4 e , d4 , e4 , g4 , a4 , g4 , e4 , d4 , barline ,
      c3 w , barline ,
      c4 e , d4 , e4 , g4 , a4 , g4 , e4 , d4 , ]
    voice 1array bass-staff
    2array piano-staff 1array <score> ;

{ t t t t t t t }
[| | factored-synthetic :> original
  original score>factor-program/factored :> program
  program ": phrase-1 ( -- seq )" contains?
  program "phrase-1 %" contains?
  program length original score>factor-program length <
  program run-emitted :> rebuilt
  original >sounding rebuilt >sounding =
  original score-spelling rebuilt score-spelling =
  original >lilypond rebuilt >lilypond =
  rebuilt score>factor-program/factored program = ] unit-test

! With no repetition worth a definition, factored
! emission is the plain program unchanged.
{ t }
[ [ c4 q , d4 e , e4 , f4 q , ] voice 1array treble-staff
  1array <score> dup score>factor-program/factored
  swap score>factor-program = ] unit-test

! A voice with a tail jump sign alone in a later bar is
! not factorized (it keeps jump-marker-at), while the
! other voice still factors; the round-trip holds.
{ t t t t }
[| | [ c4 e , d4 , e4 , g4 , a4 , g4 , e4 , d4 , barline ,
       a4 h , barline ,
       c4 e , d4 , e4 , g4 , a4 , g4 , e4 , d4 , barline ,
       b4 h , barline ,
       c4 e , d4 , e4 , g4 , a4 , g4 , e4 , d4 , barline ,
       a4 h , barline ,
       c4 e , d4 , e4 , g4 , a4 , g4 , e4 , d4 , ]
     voice 1array treble-staff
     [ c4 q , barline , barline , d4 q , ] voice
     1 "fine" jump-marker-at 1array bass-staff
     2array piano-staff 1array <score> :> original
  original score>factor-program/factored :> program
  program "phrase-1 %" contains?
  program "jump-marker-at" contains?
  program run-emitted :> rebuilt
  original >sounding rebuilt >sounding =
  original >lilypond rebuilt >lilypond = ] unit-test

! Factored emission, diatonic variants: the motive
! c d e f d e c returns at other scale degrees with the
! same alters (g a b c b a g, f g a b a g f, ...), the
! shape of imitative counterpoint. One dstep-parameterized
! definition is shared; sounding, spelling and LilyPond
! match, re-emission is byte-identical, program shorter.
:: diatonic-synthetic ( -- score )
    [ c4 s , d4 , e4 , f4 , d4 , e4 , c4 , barline ,
      g4 s , a4 , b4 , c5 , b4 , a4 , g4 , barline ,
      f4 s , g4 , a4 , b4 , a4 , g4 , f4 , barline ,
      d4 s , e4 , f4 , g4 , f4 , e4 , d4 , barline ,
      e4 s , f4 , g4 , a4 , g4 , f4 , e4 , ]
    voice 1array treble-staff
    [ c3 s , d3 , e3 , f3 , d3 , e3 , c3 , barline ,
      a3 s , b3 , c4 , d4 , c4 , b3 , a3 , barline ,
      g3 s , a3 , b3 , c4 , b3 , a3 , g3 , ]
    voice 1array bass-staff
    2array piano-staff 1array <score> ;

{ t t t t t t t }
[| | diatonic-synthetic :> original
  original score>factor-program/factored :> program
  program "( dstep -- seq )" contains?
  program "diatonic-transpose-events" contains?
  program length original score>factor-program length <
  program run-emitted :> rebuilt
  original >sounding rebuilt >sounding =
  original score-spelling rebuilt score-spelling =
  original >lilypond rebuilt >lilypond =
  rebuilt score>factor-program/factored program = ] unit-test

! Factored emission, strict variants: the pattern
! c ees g c5 ... returns a major third up as
! e g b e5 ... -- the alter sequence changes, so no
! diatonic definition can share it, but a strict
! interval-parameterized one can.
:: strict-synthetic ( -- score )
    [ c4 s , ees4 , g4 , c5 , g4 , ees4 , c4 , ees4 ,
      g4 , ees4 , c4 , ees4 , g4 , c5 , g4 , ees4 , barline ,
      c5 h , barline ,
      e4 s , g4 , b4 , e5 , b4 , g4 , e4 , g4 ,
      b4 , g4 , e4 , g4 , b4 , e5 , b4 , g4 , barline ,
      a4 h , barline ,
      c4 s , ees4 , g4 , c5 , g4 , ees4 , c4 , ees4 ,
      g4 , ees4 , c4 , ees4 , g4 , c5 , g4 , ees4 , barline ,
      g4 h , barline ,
      e4 s , g4 , b4 , e5 , b4 , g4 , e4 , g4 ,
      b4 , g4 , e4 , g4 , b4 , e5 , b4 , g4 , barline ,
      e5 h , barline ,
      c4 s , ees4 , g4 , c5 , g4 , ees4 , c4 , ees4 ,
      g4 , ees4 , c4 , ees4 , g4 , c5 , g4 , ees4 , barline ,
      b4 h , barline ,
      e4 s , g4 , b4 , e5 , b4 , g4 , e4 , g4 ,
      b4 , g4 , e4 , g4 , b4 , e5 , b4 , g4 , barline ,
      f5 h , barline ,
      c4 s , ees4 , g4 , c5 , g4 , ees4 , c4 , ees4 ,
      g4 , ees4 , c4 , ees4 , g4 , c5 , g4 , ees4 , barline ,
      d5 h , barline ,
      e4 s , g4 , b4 , e5 , b4 , g4 , e4 , g4 ,
      b4 , g4 , e4 , g4 , b4 , e5 , b4 , g4 , ]
    voice 1array treble-staff 1array <score> ;

{ t t t t t t }
[| | strict-synthetic :> original
  original score>factor-program/factored :> program
  program "( interval -- seq )" contains?
  program length original score>factor-program length <
  program run-emitted :> rebuilt
  original >sounding rebuilt >sounding =
  original score-spelling rebuilt score-spelling =
  original >lilypond rebuilt >lilypond =
  rebuilt score>factor-program/factored program = ] unit-test

! A transposed repetition containing a key-change marker
! does not become a parameterized definition (the tonic
! would have to transpose with the pattern); exact
! sharing may still happen, and the round-trip holds.
:: key-change-synthetic ( -- score )
    [ a3 "major" key-change , c4 s , d4 , e4 , f4 , e4 ,
      d4 , c4 , d4 , barline ,
      e4 "major" key-change , g4 s , a4 , b4 , c5 , b4 ,
      a4 , g4 , a4 , barline ,
      a3 "major" key-change , c4 s , d4 , e4 , f4 , e4 ,
      d4 , c4 , d4 , barline ,
      e4 "major" key-change , g4 s , a4 , b4 , c5 , b4 ,
      a4 , g4 , a4 , ]
    voice 1array treble-staff 1array <score> ;

{ t t t t }
[| | key-change-synthetic :> original
  original score>factor-program/factored :> program
  program "( interval -- seq )" contains? not
  program "( dstep -- seq )" contains? not
  program run-emitted :> rebuilt
  original >sounding rebuilt >sounding =
  original >lilypond rebuilt >lilypond = ] unit-test

! mid-bar clef and cross-staff markers emit and re-read:
! plain and factored programs round-trip the LilyPond
:: cross-score ( -- score )
    [ [ c5 q , "bass" clef-change , d5 q , 1 staff-change ,
        c3 q , barline , 0 staff-change , e5 q , ] voice
      1array treble-staff
      [ c3 q , barline , d3 q , ] voice 1array bass-staff
      2array piano-staff 1array <score> ] call ;
{ t t t }
[| | cross-score :> original
  original score>factor-program run-emitted >lilypond
  original >lilypond =
  original score>factor-program/factored run-emitted
  >lilypond original >lilypond =
  original score>factor-program dup run-emitted
  score>factor-program = ] unit-test

! tempo marks emit as authoring words and round-trip
{ t t }
[| | [ [ c4 q 1/4 72 metronome , d4 60 ritardando-start ,
         e4 ritardando-end , f4 a-tempo , ] voice
       1array treble-staff 1array <score> ] call :> original
  original score>factor-program dup
  "1/4 72 metronome" contains?
  swap run-emitted >lilypond original >lilypond = ]
unit-test

! lyric marks emit as authoring words and round-trip,
! plain and factored
{ t t t }
[| | [ [ c4 q "a-" lyric 2 "b-" lyric-verse ,
         d4 "-men" lyric , e4 "la_" lyric , f4 , ] voice
       1array treble-staff 1array <score> ] call :> original
  original score>factor-program dup
  "\"a-\" lyric 2 \"b-\" lyric-verse" contains?
  swap run-emitted >lilypond original >lilypond =
  original score>factor-program/factored run-emitted
  >lilypond original >lilypond = ]
unit-test

! transposition declarations emit as interval triple plus
! transposing, on staff and group, and round-trip exact
! (sounding concert, LilyPond written, re-emission bytes)
{ t t t t }
[| | [ [ d5 q , fis5 , ] voice 1array treble-staff
       b-flat-transposition transposing
       [ c3 q , ] voice 1array bass-staff
       [ c4 q , ] voice 1array treble-staff
       2array piano-staff f-transposition transposing
       2array <score> d4 >>tonic ] call :> original
  original score>factor-program :> program
  program "-1 -2 9/10 interval boa transposing" contains?
  program "-4 -7 2/3 interval boa transposing" contains?
  program run-emitted :> rebuilt
  original >sounding rebuilt >sounding =
  original >lilypond rebuilt >lilypond = and
  rebuilt score>factor-program program = ] unit-test

! part name, subtitle and rest compression round-trip
:: named-part-check ( -- ? ? ? )
    [ c4 w , barline , r w , ] voice 1array treble-staff
  "Flute" named 1array <score> "Suite" score-title
  "Flute" score-subtitle score-compress-rests :> original
  original score>factor-program :> program
  program "\"Flute\" named" swap subseq?
  program "\"Flute\" score-subtitle" swap subseq? and
  program "score-compress-rests" swap subseq? and
  program run-emitted :> rebuilt
  rebuilt >lilypond original >lilypond =
  rebuilt score>factor-program program = ;

{ t t t } [ named-part-check ] unit-test

! cue marks round-trip through emit
{ t }
[| | [ e4 q cue , c4 q , ] voice 1array treble-staff
  1array <score> :> original
  original score>factor-program run-emitted >lilypond
  original >lilypond = ] unit-test

! ensemble groups emit and rebuild: named forms, general
! form, nesting, group name and transposition
{ t t t }
[| | [ c4 q , ] voice 1array treble-staff "Vn1" named
  [ e4 q , ] voice 1array treble-staff "Vn2" named
  2array bracket-group "Strings" named
  [ g3 q , ] voice 1array bass-staff
  [ c3 q , ] voice 1array bass-staff
  2array f f make-ensemble-group
  2array brace-group 1array <score> :> original
  original score>factor-program :> program
  program "bracket-group" contains?
  program "make-ensemble-group" contains?
  program run-emitted >lilypond original >lilypond = ]
unit-test

! rehearsal, parenthesized accidental and notehead
! marks emit and rebuild (automatic and explicit)
{ t t t t }
[| | [ c4 q rehearsal , fis4 q parenthesized-accidental ,
       g4 q "x" notehead , barline ,
       a4 q 12 rehearsal-mark ,
       [ c5 "harmonic" notehead , e5 , ] cmn-raw chord h ,
       b4 q "B" rehearsal-mark "normal" notehead , ]
     voice 1array treble-staff "Flute" named
     [ e4 w , ] voice 1array treble-staff "Oboe" named
     2array bracket-group "Strings" named
     1array <score> :> original
     original score>factor-program :> program
     program "rehearsal ," contains?
     program "12 rehearsal-mark" contains?
     program "\"x\" notehead" contains?
     program run-emitted >lilypond original >lilypond = ]
unit-test

USING: music.notation.percussion ;
{ t } [ [ kick q , snare e , ] voice 1array
        percussion-staff 1array <score>
        score>factor-program "kick" swap subseq? ]
    unit-test
