! Notation forms demo: Frere Jacques as a four-voice round,
! assembled by canon-notation and projected to LilyPond text
! and sounding events.
! Run from the repo root:
!   factor -roots=$PWD examples/notation-canon-demo.factor
USING: arrays io kernel make math music.notation
       music.notation.forms music.notation.lilypond
       music.notation.model music.notation.pitches
       music.notation.sounding prettyprint sequences ;
IN: notation.canon.demo

: theme ( -- voice )
    [ c4 q , d4 q , e4 , c4 , barline ,
      c4 q , d4 q , e4 , c4 , barline ,
      e4 q , f4 , g4 h , barline ,
      e4 q , f4 , g4 h , barline ,
      g4 e , a4 , g4 , f4 , e4 q , c4 , barline ,
      g4 e , a4 , g4 , f4 , e4 q , c4 , barline ,
      c4 q , g3 , c4 h , barline ,
      c4 q , g3 , c4 h , ] voice ;

: piece ( -- score )
    theme 8 0 0 1 interval boa 4 canon-notation
    treble-staff 1array <score> ;

piece >lilypond print
piece >sounding length .
theme voice-total-beats .
