! Score -> Factor DSL program emission demo: the full
! Turkish March notation score (converted from the verified
! event data exactly as in turkish-march-full-notation.factor)
! is emitted as a Factor program, the program is evaluated,
! and the rebuilt score is compared with the original:
! sounding, spelling, LilyPond, and byte-identical
! re-emission. The same is done after fold-repeats-score,
! so the size effect of showing repeat structure instead of
! written-out repetitions is measured on a real piece.
!
! Run from the repo root:
!   factor -roots=$PWD examples/emit-demo.factor
! Prints the verdicts and sizes, and writes the two emitted
! programs in the current directory for inspection:
! turkish-march-emitted.factor and
! turkish-march-emitted-folded.factor. Each is runnable:
! evaluate it, then call score in emitted-score.
USING: accessors arrays combinators eval io io.encodings.utf8
       io.files kernel locals make math math.parser music.notation
       music.notation.emit music.notation.forms
       music.notation.from-events music.notation.lilypond
       music.notation.model music.notation.pitches
       music.notation.sounding parser prettyprint sequences
       sorting splitting vocabs words ;
IN: emit-demo

<< "examples/turkish-march.factor" run-file >>
USE: turkish-march

! --- the full score, as in turkish-march-full-notation ---

: rh-spelling ( midi bar -- letter alter ) sharp-spelling ;

:: lh-spelling ( midi bar -- letter alter )
    midi 12 mod 3 = [
        bar 32 >= bar 40 < and [ 1 1 ] [ 2 -1 ] if
    ] [ midi bar sharp-spelling ] if ;

: with-key-changes ( voices -- voices' )
    [ 24 a3 "major" key-change-at
      64 a3 "minor" key-change-at
      88 a3 "major" key-change-at ] map ;

: piece ( -- score )
    rh [ rh-spelling ] a3 <event-config> event-bars>voices
    with-key-changes treble-staff
    lh [ lh-spelling ] a3 <event-config> event-bars>voices
    with-key-changes bass-staff 2array piano-staff 1array <score>
    a3 >>tonic "minor" >>mode { 2 4 } >>time 1/4 pickup
    "Rondo alla Turca" score-title
    "Wolfgang Amadeus Mozart" score-composer ;

! --- emission, evaluation, comparison ---

:: run-emitted ( string -- score )
    string ( -- ) eval
    "score" "emitted-score" lookup-word execute( -- score ) ;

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

:: verdict ( label ok? -- )
    label write ": " write ok? "MATCH" "DIFFER" ? print ;

:: report ( name score path -- )
    score score>factor-program :> program
    program path utf8 set-file-contents
    program run-emitted :> rebuilt
    name print
    "  program: " write program length number>string write
    " bytes, " write
    program split-lines length number>string write
    " lines -> " write path print
    "  sounding events: " write
    score >sounding length number>string print
    "  sounding" score >sounding rebuilt >sounding = verdict
    "  spelling" score score-spelling
    rebuilt score-spelling = verdict
    "  lilypond" score >lilypond rebuilt >lilypond = verdict
    "  re-emission identical"
    rebuilt score>factor-program program = verdict ;

:: main ( -- )
    "Turkish March, written out" piece
    "turkish-march-emitted.factor" report
    "Turkish March, repeat-folded" piece fold-repeats-score
    "turkish-march-emitted-folded.factor" report ;

MAIN: main
