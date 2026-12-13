! Repeat-folding demo: the Frere Jacques theme is four bar
! pairs, each stated twice. fold-repeats turns the eight
! written-out bars into four \repeat volta 2 sections, with
! sounding events unchanged.
! Run from the repo root:
!   factor -roots=$PWD examples/repeat-fold-demo.factor
USING: accessors arrays io kernel make music.notation
       music.notation.forms music.notation.lilypond
       music.notation.pitches music.notation.sounding
       prettyprint sequences ;
IN: notation.repeat-fold.demo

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
    theme 1array treble-staff 1array <score> ;

"bars before: " write theme bars>> length .
"bars after:  " write theme fold-repeats bars>> length .
"sounding unchanged: " write
theme fold-repeats >sounding theme >sounding = .
"folded LilyPond:" print
piece fold-repeats-score >lilypond print
