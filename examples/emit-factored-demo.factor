! Score -> Factor DSL program emission with shared
! definitions: score>factor-program/factored extracts
! repeated event subsequences into named phrase-N
! definitions spliced in with %. Measured here on the two
! real pieces, against plain emission and, for the Turkish
! March, against fold-repeats-score and the combination.
! Each form is evaluated and compared with the original:
! sounding, spelling, LilyPond, and byte-identical
! re-emission in the same form.
!
! The Turkish March more than halves: its phrases repeat
! exactly and transposed, across both hands, and
! definitions nest. Folding first hides the repetitions
! inside repeat-section bodies, where the stream search
! cannot see them, so folded+factored barely improves on
! folded alone -- factored alone is the smaller program.
! The Bach Invention's imitation is transposed, so it
! shares parameterized definitions instead: the motive
! returns at other scale degrees with the same alters,
! which a dstep-parameterized definition captures
! (strict interval-parameterized definitions cover
! variants whose alters change). Two diatonic definitions
! -- the motive and the sequence figure -- shrink it
! from 4,740 to 4,467 bytes.
!
! Run from the repo root:
!   factor -roots=$PWD examples/emit-factored-demo.factor
! Prints the size table and verdicts, and writes the
! factored Turkish March and Bach programs in the
! current directory for inspection:
! turkish-march-emitted-factored.factor and
! bach-invention1-emitted-factored.factor. They are
! runnable: evaluate, then call score in emitted-score.
USING: eval io io.encodings.utf8 io.files kernel locals
       math.parser music.notation.emit music.notation.forms
       music.notation.lilypond music.notation.sounding
       parser sequences splitting vocabs words ;
IN: emit-factored-demo

<< "examples/emit-demo.factor" run-file >>
<< "examples/bach-invention1-notation.factor" run-file >>
USE: emit-demo
USE: bach-invention1.notation

:: run-emitted ( string -- score )
    string ( -- ) eval
    "score" "emitted-score" lookup-word execute( -- score ) ;

:: verdict ( label ok? -- )
    label write ": " write ok? "MATCH" "DIFFER" ? print ;

:: report ( name score quot path -- )
    score quot call( score -- string ) :> program
    path [ program path utf8 set-file-contents ] when
    program run-emitted :> rebuilt
    name print
    "  program: " write program length number>string write
    " bytes, " write
    program split-lines length number>string write
    " lines" print
    "  sounding" score >sounding rebuilt >sounding = verdict
    "  spelling" score emit-demo:score-spelling
    rebuilt emit-demo:score-spelling = verdict
    "  lilypond" score >lilypond rebuilt >lilypond = verdict
    "  re-emission identical"
    rebuilt quot call( score -- string ) program = verdict ;

:: main ( -- )
    "Turkish March, plain" emit-demo:piece
    [ score>factor-program ] f report
    "Turkish March, repeat-folded"
    emit-demo:piece fold-repeats-score
    [ score>factor-program ] f report
    "Turkish March, factored" emit-demo:piece
    [ score>factor-program/factored ]
    "turkish-march-emitted-factored.factor" report
    "Turkish March, folded+factored"
    emit-demo:piece fold-repeats-score
    [ score>factor-program/factored ] f report
    "Bach Invention No. 1, plain"
    bach-invention1.notation:piece
    [ score>factor-program ] f report
    "Bach Invention No. 1, factored"
    bach-invention1.notation:piece
    [ score>factor-program/factored ]
    "bach-invention1-emitted-factored.factor" report ;

MAIN: main
