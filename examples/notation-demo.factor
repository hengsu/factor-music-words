! Notation DSL demo: author a short piece once, project it to
! LilyPond text for engraving and to sounding events.
! Run from the repo root:
!   factor -roots=$PWD examples/notation-demo.factor
USING: arrays io kernel make music.notation music.notation.lilypond
       music.notation.pitches music.notation.sounding
       prettyprint sequences ;
IN: notation.demo

: melody ( -- voice )
    [ c4 q mf slur-start , e4 , g4 , e4 slur-end , barline ,
      [ f4 e , e4 e , d4 e , ] cmn-raw triplet ,
      d4 q tie , d4 e , c4 q. , ] voice ;

: bass ( -- voice )
    [ c3 h , g2 , barline , f2 h , c3 , ] voice ;

: piece ( -- score )
    melody bass 2array treble-staff 1array <score> ;

piece >lilypond print
piece >sounding .
