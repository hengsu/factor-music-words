! Two-hand accompaniment demo: the night piece's opening
! skeleton (F major I-IV-vi-V7, 3/4, F tonic, septimal
! tuning) realized by both hands in every two-hand
! texture. Each texture prints its validation count and
! harmony-check verdict; the oom-pah grand staff's
! LilyPond is printed first.
!
! Run from the repo root:
!   factor -roots=$PWD examples/two-hand-accompaniment-demo.factor
USING: accessors formatting io kernel locals make math
       math.parser music.notation
       music.notation.accompaniment music.notation.harmony
       music.notation.lilypond music.notation.model
       music.notation.pitches music.notation.tuning
       sequences strings ;
IN: two-hand-accompaniment-demo

: skeleton ( -- seq )
    [ f2 major-chord 3 chord-beats ,
      bes2 major-chord 3 chord-beats ,
      d3 minor-chord 3 chord-beats ,
      c3 dominant7-chord 3 chord-beats , ] progression ;

: opts ( -- options )
    <accompaniment-options> { 3 4 } accompaniment-meter
    "pp" accompaniment-dynamic ;

:: grand-score ( texture -- score )
    skeleton texture opts accompaniment-grand-staff
    f4 >>tonic "major" >>mode "septimal" >>tuning-name
    "Two-hand accompaniment demo" score-title ;

:: report ( texture -- )
    texture grand-score :> score
    texture write ": validate errors " write
    score validate-score [ severity>> "error" = ] count
    number>string print
    score harmony-check harmony-verdict "  " prepend print ;

: main ( -- )
    f4 [ septimal-tuning [
        "oom-pah" grand-score >lilypond print
        two-hand-textures [ report ] each
    ] with-tuning ] with-tonic ;
MAIN: main
