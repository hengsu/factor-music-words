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

[ { } <score> "meantone" >>tuning-name
  score>factor-program ] must-fail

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
