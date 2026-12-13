! Ornament realization and tempo map demo.
! The written score carries ornament and tempo marks;
! engraving prints them, the sounding projection keeps
! the written notes, and the MIDI performance layer
! realizes them: prall/mordent/turn/trill segments on
! the beat with diatonic neighbors, an arpeggiated
! chord, a metronome mark, a ritardando sampled every
! beat in the conductor track, and a-tempo restoring
! the metronome tempo.
! Run from the repo root:
!   factor -roots=$PWD examples/ornament-tempo-demo.factor
USING: arrays eval io kernel locals make music.notation
       music.notation.emit music.notation.from-musicxml
       music.notation.lilypond music.notation.midi
       music.notation.musicxml music.notation.pitches
       music.notation.sounding sequences vocabs words ;
IN: ornament-tempo.demo

: piece ( -- score )
    [ e4 q 1/4 72 metronome prall , d4 q mordent ,
      c4 q turn , d4 q trill , barline ,
      [ c4 , e4 , g4 , ] cmn-raw chord h arpeggio
      48 ritardando-start ,
      c5 q , b4 q ritardando-end , barline ,
      a4 q a-tempo , g4 q , e4 h , ] voice
    1array treble-staff 1array <score>
    "Ornament and tempo demo" score-title ;

:: verdict ( label ok -- )
    label write ": " write ok "MATCH" "DIFFER" ? print ;

:: run-emitted ( string -- score )
    string ( -- ) eval
    "score" "emitted-score" lookup-word execute( -- score ) ;

:: main ( -- )
    piece >lilypond print
    "written sounding events (ornaments unrealized)"
    piece >sounding length 12 = verdict
    piece >midi-bytes :> midi
    "ritardando end tempo 48 in conductor track"
    B{ 255 81 3 19 18 208 } midi subseq? verdict
    "a-tempo restores 72 in conductor track"
    B{ 135 64 255 81 3 12 183 53 } midi subseq?
    verdict
    piece >musicxml musicxml>notation-score :> back
    "sounding (MusicXML round-trip; mark order may vary)"
    piece >sounding back >sounding = verdict
    "lilypond (emit round-trip)"
    piece >lilypond
    piece score>factor-program run-emitted >lilypond =
    verdict ;

main
