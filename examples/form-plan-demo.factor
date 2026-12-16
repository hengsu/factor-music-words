! Form skeleton generation demo: the night piece's
! opening motive (4 bars, F major, 3/4) realized under
! ternary, rondo and sonata plans, F tonic, septimal
! tuning, oom-pah accompaniment from each plan's
! harmonic skeleton. Each plan prints its section
! listing, validation count and harmony verdict; the
! ternary score's LilyPond is printed first (compile it
! with LilyPond for the engraved check).
!
! Run from the repo root:
!   factor -roots=$PWD examples/form-plan-demo.factor
USING: accessors io kernel locals make math math.parser music.notation
       music.notation.form-plan music.notation.harmony
       music.notation.lilypond music.notation.model
       music.notation.pitches music.notation.tuning
       sequences strings ;
IN: form-plan-demo

: motive ( -- voice )
    [ a4 q pp , c5 h , barline ,
      bes4 q , a4 q , g4 q , barline ,
      a4 q , f4 q , a4 q , barline ,
      c5 h. , ] voice ;

:: plan-with ( plan -- plan' )
    plan { 3 4 } plan-meter 56 plan-tempo
    "septimal" plan-tuning ;

:: report ( label plan -- )
    plan plan-summary print
    plan motive "oom-pah" plan-realize :> score
    label write ": validate errors " write
    score validate-score [ severity>> "error" = ] count
    number>string print
    score harmony-check harmony-verdict "  " prepend
    print ;

:: main ( -- )
    f4 [ septimal-tuning [
        f4 "major" { 4 4 4 } ternary-plan plan-with :> ternary
        ternary motive "oom-pah" plan-realize
        "Form plan demo (ternary)" score-title
        >lilypond print
        "ternary" ternary report
        "rondo" f4 "major" { 4 4 4 4 4 } rondo-plan
        plan-with report
        "sonata" f4 "major" { 4 4 4 4 4 } sonata-plan
        plan-with report
        f4 "major" 40 minuet-trio-plan/total
        plan-summary print
    ] with-tuning ] with-tonic ;
MAIN: main
