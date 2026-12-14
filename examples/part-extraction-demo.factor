! Part extraction demo.
!
! Three extractions: soprano and alto voice parts out of
! a hymn-style SATB score (shared staves, lyrics on the
! soprano), the B-flat clarinet part out of the
! lyrics/transposing demo score (written D major, sounds
! C major), and a flute part with long rests whose run is
! broken by a meter change and a rehearsal mark declared
! in another part. Each part keeps the header, takes the
! part name as subtitle, compresses whole-bar rests, and
! sounds exactly like its voice did in the full score.
!
! Outputs go outside the repo: LilyPond sources to
! ~/workspace/your_files/. Compile the PDFs with e.g.
!   lilypond -o ~/workspace/your_files/part-soprano \
!       ~/workspace/your_files/part-soprano.ly
!
! Run from the repo root:
!   factor -roots=$PWD examples/part-extraction-demo.factor
USING: accessors arrays combinators eval io io.encodings.utf8
       io.files kernel locals make music.notation
       music.notation.emit music.notation.lilypond
       music.notation.model music.notation.parts
       music.notation.pitches music.notation.sounding
       music.notation.tuning sequences splitting vocabs
       words ;
IN: part-extraction-demo

! --- a hymn-style SATB score ---

: soprano-voice ( -- voice )
    [ a4 q "O" lyric , b4 "Haupt" lyric , cis5 h
      "voll" lyric , barline ,
      d5 q "Blut" lyric , cis5 "und" lyric ,
      b4 h "Wun-" lyric , barline ,
      a4 w "-den" lyric fermata , ] voice stem-up ;

: alto-voice ( -- voice )
    [ fis4 q , g4 , a4 h , barline ,
      a4 q , a4 , g4 h , barline ,
      fis4 w fermata , ] voice stem-down ;

: tenor-voice ( -- voice )
    [ d4 q , d4 , e4 h , barline ,
      fis4 q , e4 , d4 h , barline ,
      d4 w fermata , ] voice stem-up ;

: bass-voice ( -- voice )
    [ d3 q , g3 , a3 h , barline ,
      b3 q , a3 , b3 h , barline ,
      d3 w fermata , ] voice stem-down ;

: chorale ( -- score )
    soprano-voice alto-voice 2array treble-staff
    tenor-voice bass-voice 2array bass-staff 2array
    "ChoirStaff" swap make-staff-group "Choir" named
    1array <score>
    d4 >>tonic
    "O Haupt voll Blut und Wunden" score-title
    "Johann Sebastian Bach" score-composer
    "BWV 244" score-opus ;

! --- the lyrics/transposing demo score, staves named ---

: clarinet-voice ( -- voice )
    d4 [ [ d4 q , e4 , fis4 , g4 , barline ,
           a4 q , b4 , cis5 , d5 , barline ,
           d5 q , cis5 , b4 , a4 , barline ,
           g4 q , fis4 , e4 , d4 , ] voice ] with-tonic ;

: vocal-voice ( -- voice )
    [ c4 "major" key-change ,
      f4 q "Sing-" lyric , a4 "-ing" lyric ,
      d5 h "soft-" lyric , barline ,
      a4 q "-ly" lyric , f4 "through" lyric ,
      a4 h "the" lyric , barline ,
      d5 q "fall-" lyric , a4 "-ing_" lyric tie ,
      a4 q , f4 "home-" lyric , barline ,
      a4 q "-ward" lyric , f4 "now" lyric ,
      d4 h "." lyric , ] voice ;

: clarinet-score ( -- score )
    clarinet-voice 1array treble-staff
    b-flat-transposition transposing
    "Clarinet in B-flat" named
    vocal-voice 1array treble-staff "Voice" named
    2array <score>
    d4 >>tonic { 4 4 } >>time
    "Lyrics and Transposing Instruments" score-title
    "Factor Music Words" score-composer ;

! --- synthetic long rests ---

: flute-voice ( -- voice )
    [ r w , barline , r w , barline , r w , barline ,
      r w , barline , r h. , barline , r h. , barline ,
      r h. "B" text-above , barline , r h. , barline ,
      a5 h. , ] voice ;

: cello-voice ( -- voice )
    [ d3 q 1/4 60 metronome , a3 , d4 h , barline ,
      d3 w , barline , d3 w , barline , d3 w , barline ,
      3 4 time-change , d3 h. , barline , d3 h. , barline ,
      d3 h. , barline , d3 h. , barline , d3 h. , ] voice ;

: rest-score ( -- score )
    flute-voice 1array treble-staff "Flute" named
    cello-voice 1array bass-staff "Cello" named
    2array <score> d4 >>tonic "Long Rests" score-title ;

! --- verdicts ---

:: verdict ( label ok? -- )
    label write ": " write ok? "MATCH" "MISMATCH" ? print ;

:: part-check ( label part voice -- )
    label " sounding" append
    part >sounding voice >sounding = verdict
    label " validate clean" append
    part validate-score empty? verdict ;

:: write-part ( part name -- )
    part >lilypond
    "\\version \"2.24.4\"\n" swap append
    "~/workspace/your_files/part-" name append ".ly" append
    dup "wrote " write print
    utf8 set-file-contents ;

:: run-emitted ( string -- score )
    string ( -- ) eval
    "score" "emitted-score" lookup-word execute( -- score ) ;

:: main ( -- )
    chorale 0 0 "Soprano" extract-voice-part :> soprano
    chorale 0 1 "Alto" extract-voice-part :> alto
    "soprano" soprano soprano-voice part-check
    "alto" alto alto-voice part-check
    "soprano subtitle and lyrics"
    soprano subtitle>> "Soprano" =
    soprano >lilypond "O Haupt voll" swap subseq? and
    verdict
    clarinet-score "Clarinet in B-flat" extract-part/named
    :> clarinet
    "clarinet sounding (concert)"
    clarinet >sounding
    clarinet-score staves>> first >sounding = verdict
    "clarinet validate clean"
    clarinet validate-score empty? verdict
    "clarinet written D major with transposition"
    clarinet >lilypond
    [ "\\key d \\major" swap subseq? ]
    [ "\\transposition bes" swap subseq? ]
    [ "subtitle = \"Clarinet in B-flat\"" swap subseq? ]
    tri and and verdict
    "clarinet emit round-trip LilyPond"
    clarinet score>factor-program run-emitted >lilypond
    clarinet >lilypond = verdict
    rest-score "Flute" extract-part/named :> flute
    "flute" flute flute-voice part-check
    "flute rests: tempo bar, R1*3, meter change, rehearsal break"
    flute >lilypond
    [ "\\tempo 4 = 60 r1 | R1*3" swap subseq? ]
    [ "\\time 3/4 R2.*2" swap subseq? ]
    [ "r2.^\\markup { \"B\" }" swap subseq? ]
    tri and and verdict
    "flute tempo merged from cello"
    flute >lilypond "\\tempo 4 = 60" swap subseq? verdict
    soprano "soprano" write-part
    alto "alto" write-part
    clarinet "clarinet" write-part
    flute "flute-rests" write-part ;

main
