! Cross-staff voice and mid-bar clef change demo.
! The right-hand voice descends across the grand staff
! (1 staff-change ,) and returns (0 staff-change ,)
! while the left-hand voice keeps its own line; the
! left hand also changes clef mid-bar and back at the
! next bar head. One voice throughout: sounding, ties
! and spans continue across the staff move.
! Run from the repo root:
!   factor -roots=$PWD examples/cross-staff-demo.factor
USING: arrays eval io kernel locals make music.notation
       music.notation.emit music.notation.from-musicxml
       music.notation.lilypond music.notation.musicxml
       music.notation.pitches music.notation.sounding
       sequences vocabs words ;
IN: cross-staff.demo

: right-hand ( -- voice )
    [ c5 e , b4 , a4 , g4 , 1 staff-change , f4 , e4 ,
      d4 , c4 , barline ,
      0 staff-change , e4 q , g4 , c5 h , ] voice stem-up ;

: left-hand ( -- voice )
    [ c3 h , "treble" clef-change , e4 h , barline ,
      "bass" clef-change , c3 w , ] voice stem-down ;

: piece ( -- score )
    right-hand 1array treble-staff
    left-hand 1array bass-staff
    2array piano-staff 1array <score>
    "Cross-staff demo" score-title ;

:: verdict ( label ok -- )
    label write ": " write ok "MATCH" "DIFFER" ? print ;

:: run-emitted ( string -- score )
    string ( -- ) eval
    "score" "emitted-score" lookup-word execute( -- score ) ;

:: main ( -- )
    piece >lilypond print
    piece >musicxml musicxml>notation-score :> back
    "sounding (MusicXML round-trip)"
    piece >sounding back >sounding = verdict
    "lilypond (MusicXML round-trip)"
    piece >lilypond back >lilypond = verdict
    "lilypond (emit round-trip)"
    piece >lilypond
    piece score>factor-program run-emitted >lilypond = verdict ;

main
