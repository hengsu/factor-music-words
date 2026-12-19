! Percussion demo: drum kit groove plus orchestral hits,
! projected to LilyPond (DrumStaff + \drummode), sounding
! events, MusicXML and MIDI. Run from the repo root:
!   factor -roots=$PWD examples/percussion-demo.factor
USING: arrays io kernel music.notation
       music.notation.lilypond music.notation.midi
       music.notation.musicxml music.notation.percussion
       music.notation.pitches music.notation.sounding
       prettyprint sequences ;
IN: percussion.demo

: kit ( -- voice )
    [ [ kick , hihat-closed , ] cmn-raw chord e ,
      hihat-closed e , snare e , hihat-closed e ,
      [ kick , hihat-open , ] cmn-raw chord e ,
      hihat-closed e , snare e flam , hihat-closed e ,
      barline ,
      kick q , snare q drum-roll , crash h , ] voice ;

: orchestra ( -- voice )
    [ triangle q , r q , tamtam h , barline ,
      triangle q , r q , cymbal h , ] voice ;

: timpani-part ( -- voice )
    [ r w , barline , c2 q timpani , g2 q timpani ,
      c3 h timpani , ] voice ;

: piece ( -- score )
    kit 1array percussion-staff
    orchestra 1array percussion-1-staff
    timpani-part 1array bass-staff
    3array <score> "Percussion demo" score-title ;

piece >lilypond print
piece >sounding .
piece >musicxml length .
piece 120 score>midi-bytes length .
