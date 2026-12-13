! Re-notation demo: Frere Jacques under retrograde, strict
! inversion about C4, and augmentation by 2, each re-barred
! and decomposed into writable durations by
! music.notation.forms. The output is a complete LilyPond
! file (verdicts ride along as comments):
!   factor -roots=$PWD examples/renotation-demo.factor > /tmp/renotation.ly
!   lilypond -o /tmp/renotation /tmp/renotation.ly
USING: accessors arrays io kernel locals make math
       music.notation music.notation.forms
       music.notation.lilypond music.notation.model
       music.notation.pitches music.notation.sounding
       sequences sorting ;
IN: renotation.demo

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

:: emit-score ( score label -- )
    "\\markup { \"" label append "\" }" append print
    "\\score { " score >lilypond append " }" append print ;

:: verdict ( label ok? -- )
    "% " label append ": " append
    ok? "MATCH" "MISMATCH" ? append print ;

:: mirror-sounding ( voice -- sounding )
    voice voice-total-beats :> total
    voice >sounding [ first3 :> dur :> ratio :> onset
        total onset dur + - ratio dur 3array ] map sort ;

"\\version \"2.24.0\"" print
piece "Frere Jacques" emit-score
piece retrograde-score "Retrograde" emit-score
piece c4 invert-score "Inversion about C4" emit-score
piece 2 augment-score "Augmentation x2" emit-score

"retrograde sounding mirrors the original"
theme retrograde-voice >sounding
theme mirror-sounding = verdict
:: scaled-sounding ( voice factor -- sounding )
    voice >sounding [ first3 :> dur :> ratio :> onset
        onset factor * ratio dur factor * 3array ] map ;

"augmentation sounding scales by 2"
theme 2 augment-voice >sounding
theme 2 scaled-sounding = verdict
"all four scores validate without errors"
piece piece retrograde-score piece c4 invert-score
piece 2 augment-score 4array
[ validate-score validation-errors empty? ] all? verdict
