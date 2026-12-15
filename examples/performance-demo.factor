! Performance layer completion demo.
! Three short pieces exercise what the MIDI performance
! layer now realizes beyond dynamics/ornaments/tempo:
!
! 1. String technique: pizzicato (program 45) switches to
!    arco (48), con sordino (49, softer) to senza
!    sordino, down/up-bow velocity shaping. Two voices
!    in a bracket group, like a quartet excerpt.
! 2. Swing: score-swing 2/3 delays offbeat eighths;
!    the notation (and LilyPond) stays straight eighths.
! 3. Breath and phrase: a breath mark inserts 1/4 beat
!    of silence in its voice, a phrase slur arcs the
!    velocity (+8 at the midpoint).
!
! Humanization is checked for determinism (same seed,
! same bytes; no seed, byte-identical to plain).
! MIDI files are written to ~/workspace/your_files/.
! Run from the repo root:
!   factor -roots=$PWD examples/performance-demo.factor
USING: arrays assocs io io.encodings.binary io.files kernel
       locals make math music.notation music.notation.emit
       music.notation.from-musicxml music.notation.lilypond
       music.notation.midi music.notation.musicxml
       music.notation.pitches music.notation.sounding
       sequences sets sorting vocabs words ;
IN: performance.demo

: strings ( -- score )
    [ e5 q pizzicato forte , d5 , c5 , d5 , barline ,
      e5 q arco down-bow , d5 up-bow , c5 h con-sordino ,
      barline , d5 q senza-sordino , e5 h. , ] voice
    1array treble-staff "Violin" named
    [ c3 q pizzicato , g2 , c3 , g2 , barline ,
      c3 q arco , g2 , c3 h , barline ,
      g2 q , c3 h. , ] voice
    1array bass-staff "Cello" named
    2array bracket-group 1array <score>
    "String technique demo" score-title ;

: swing-piece ( -- score )
    [ c5 e , d5 , e5 , d5 , c5 , d5 , e5 q , barline ,
      g4 e , a4 , b4 , a4 , g4 h , ] voice
    1array treble-staff 1array <score>
    2/3 score-swing
    "Swing demo" score-title ;

: breath-phrase ( -- score )
    [ e5 q phrase-slur-start , d5 , c5 , d5 breath ,
      barline , e5 q , d5 , c5 h phrase-slur-end , ] voice
    1array treble-staff 1array <score>
    "Breath and phrase demo" score-title ;

:: verdict ( label ok -- )
    label write ": " write ok "MATCH" "DIFFER" ? print ;

:: programs ( score -- programs )
    score score>performance-events
    [ 4 swap nth ] map members sort ;

:: main ( -- )
    strings >lilypond print
    "programs 45/48/49 all present"
    strings programs { 45 48 49 } = verdict
    "pizzicato program change in MIDI bytes"
    strings >midi-bytes >array 45 swap member? verdict
    "swing offbeat onset at 2/3"
    swing-piece score>performance-events second first
    2/3 = verdict
    "swing notation still straight (sounding onset 1/2)"
    swing-piece >sounding second first 1/2 = verdict
    "breath delays next onset by 1/4 beat"
    breath-phrase score>performance-events
    [ first ] map { 0 1 2 3 17/4 21/4 25/4 } = verdict
    "phrase arc peaks above the ends"
    breath-phrase score>performance-events
    [ fourth ] map dup maximum swap first > verdict
    "humanization deterministic, off byte-identical"
    swing-piece dup dup
    112 H{ { "humanize-seed" 7 } } score>midi-bytes/options
    swap 112 H{ { "humanize-seed" 7 } }
    score>midi-bytes/options =
    swap dup >midi-bytes
    swap 112 H{ } score>midi-bytes/options = and verdict
    "musicxml round-trip (breath/sordino marks)"
    breath-phrase >musicxml musicxml>notation-score
    >sounding breath-phrase >sounding = verdict
    strings >midi-bytes
    "~/workspace/your_files/performance-strings.mid"
    binary set-file-contents
    swing-piece >midi-bytes
    "~/workspace/your_files/performance-swing.mid"
    binary set-file-contents
    breath-phrase >midi-bytes
    "~/workspace/your_files/performance-breath-phrase.mid"
    binary set-file-contents ;

main
