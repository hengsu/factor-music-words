! Accompaniment generation demo: one harmonic skeleton
! (F major I-IV-vi-V7, 3/4, the night piece's opening
! world) realized in every texture under a fixed melody,
! F tonic, septimal tuning. Each texture prints its
! validation count, harmony-check verdict and tuning
! summary; the oom-pah score's LilyPond is printed first
! (compile it with LilyPond for the engraved check).
!
! Run from the repo root:
!   factor -roots=$PWD examples/accompaniment-demo.factor
USING: accessors arrays formatting io kernel locals make
       math math.parser music.notation
       music.notation.accompaniment music.notation.analysis
       music.notation.harmony music.notation.lilypond
       music.notation.model music.notation.pitches
       music.notation.tuning sequences strings ;
IN: accompaniment-demo

: melody ( -- voice )
    [ a4 q pp , c5 h , barline ,
      bes4 q , a4 q , g4 q , barline ,
      a4 q , f4 q , a4 q , barline ,
      c5 h. , ] voice ;

: skeleton ( -- seq )
    [ f2 major-chord 3 chord-beats ,
      bes2 major-chord 3 chord-beats ,
      d3 minor-chord 3 chord-beats ,
      c3 dominant7-chord 3 chord-beats , ] progression ;

: opts ( -- options )
    <accompaniment-options> { 3 4 } accompaniment-meter
    "pp" accompaniment-dynamic ;

:: score-with ( accompaniment -- score )
    melody 1array treble-staff
    accompaniment 1array bass-staff
    2array piano-staff 1array <score>
    f4 >>tonic "major" >>mode "septimal" >>tuning-name
    { 3 4 } >>time "Accompaniment demo" score-title ;

:: print-analysis ( analysis -- )
    analysis name>> analysis exact-triads>>
    analysis triads>> analysis exact-sevenths>>
    analysis sevenths>>
    analysis mean-deviation>> >float
    "  %s: exact triads %d/%d, exact sevenths %d/%d, mean %.2f cents\n"
    printf ;

:: report ( label accompaniment -- )
    accompaniment score-with :> score
    label write ": validate errors " write
    score validate-score [ severity>> "error" = ] count
    number>string print
    score harmony-check harmony-verdict "  " prepend print
    score harmony-tuning-summary
    [ name>> "septimal" = ] filter
    [ print-analysis ] each ;

: main ( -- )
    f4 [ septimal-tuning [
        skeleton opts oom-pah-voice score-with
        >lilypond print
        "oom-pah" skeleton opts oom-pah-voice report
        "alberti" skeleton opts alberti-voice report
        "arpeggio-up" skeleton opts arpeggio-up-voice report
        "arpeggio-down" skeleton opts arpeggio-down-voice
        report
        "arpeggio-up-down"
        skeleton opts arpeggio-up-down-voice report
        "block-chords" skeleton opts block-chord-voice report
        "walking-bass" skeleton opts walking-bass-voice report
        "countermelody"
        skeleton opts melody accompaniment-melody
        countermelody-voice report
        "ostinato" skeleton opts ostinato-voice report
        "pedal" skeleton f2 opts pedal-voice report
    ] with-tuning ] with-tonic ;
MAIN: main
