! Lyrics and transposing instruments demo.
!
! A B-flat clarinet staff written in D major (the D-major
! scale up and down) sounds in C major, and a vocal staff
! in C major carries two verses of lyrics: verse 1 assigned
! whole-line with lyric-line, verse 2 written per note with
! lyric-verse. Both verses hyphenate, and both put a melisma
! extender on the tied note in bar 3.
!
! The score tonic is D, the written key: the clarinet is
! authored under a D tonic (with-tonic) so its written scale
! sounds as exact C-major triadic ratios (the B-flat preset
! ratio 9/10 is the minor tone down), and the clarinet staff
! comes first so the MusicXML initial key is the written
! key, which is the tonic the importer re-derives ratios
! under. The voice declares C major by key-change and its
! melody uses only D, F and A pitch classes, whose triadic
! ratios are the same under a C tonic and a D tonic, so the
! MusicXML round-trip preserves sounding exactly instead of
! shifting comma placement on one staff.
!
! Outputs go outside the repo: the LilyPond source and the
! MIDI file to ~/workspace/your_files/, the concert-pitch
! LilyPond source to /tmp/. Compile the PDF with e.g.
!   lilypond -o ~/workspace/your_files/lyrics-transposing-demo \
!       ~/workspace/your_files/lyrics-transposing-demo.ly
!
! Run from the repo root:
!   factor -roots=$PWD examples/lyrics-transposing-demo.factor
USING: accessors arrays combinators eval io io.encodings.utf8
       io.files
       kernel locals make math math.parser music.midi
       music.notation music.notation.emit
       music.notation.from-musicxml music.notation.lilypond
       music.notation.midi music.notation.model
       music.notation.musicxml music.notation.pitches
       music.notation.sounding music.notation.tuning
       sequences sorting vocabs words ;
IN: lyrics-transposing-demo

! --- the piece ---

: clarinet-voice ( -- voice )
    d4 [ [ d4 q , e4 , fis4 , g4 , barline ,
           a4 q , b4 , cis5 , d5 , barline ,
           d5 q , cis5 , b4 , a4 , barline ,
           g4 q , fis4 , e4 , d4 , ] voice ] with-tonic ;

: vocal-voice ( -- voice )
    [ c4 "major" key-change ,
      f4 q 2 "Dream-" lyric-verse ,
      a4 2 "-ing" lyric-verse ,
      d5 h 2 "gent-" lyric-verse , barline ,
      a4 q 2 "-ly" lyric-verse ,
      f4 2 "through" lyric-verse ,
      a4 h 2 "the" lyric-verse , barline ,
      d5 q 2 "star-" lyric-verse ,
      a4 2 "-light_" lyric-verse tie ,
      a4 q , f4 2 "gleam-" lyric-verse , barline ,
      a4 q 2 "-ing" lyric-verse ,
      f4 2 "soft-" lyric-verse ,
      d4 h 2 "-ly." lyric-verse , ] voice
    { "Sing-" "-ing" "soft-" "-ly" "through" "the"
      "fall-" "-ing_" "home-" "-ward" "now." }
    lyric-line ;

: piece ( -- score )
    clarinet-voice 1array treble-staff
    b-flat-transposition transposing
    vocal-voice 1array treble-staff 2array <score>
    d4 >>tonic { 4 4 } >>time
    "Lyrics and Transposing Instruments" score-title
    "Factor Music Words" score-composer ;

! --- verdicts ---

:: verdict ( label ok? -- )
    label write ": " write ok? "MATCH" "MISMATCH" ? print ;

:: staff-ratios ( score n -- ratios )
    n score staves>> nth >sounding [ second ] map ;

: expected-clarinet-ratios ( -- ratios )
    { 1 10/9 5/4 4/3 3/2 5/3 15/8 2
      2 15/8 5/3 3/2 4/3 5/4 10/9 1 } ;

: expected-vocal-ratios ( -- ratios )
    { 4/3 5/3 20/9 5/3 4/3 5/3 20/9 5/3 4/3 5/3 4/3 10/9 } ;

:: sounding-check ( score -- )
    "clarinet written D major sounds C major (exact ratios)"
    score 0 staff-ratios expected-clarinet-ratios = verdict
    "vocal sounding ratios (exact under C and D tonics)"
    score 1 staff-ratios expected-vocal-ratios = verdict ;

:: validate-check ( score -- )
    score validate-score :> issues
    "validate-score errors/warnings: " write
    issues [ severity>> "error" = ] count number>string write
    "/" write
    issues [ severity>> "warning" = ] count number>string print
    "validate-score clean" issues empty? verdict ;

:: lilypond-check ( score -- )
    "written LilyPond declares \\transposition bes"
    score >lilypond "\\transposition bes" swap subseq? verdict
    "written LilyPond has two lyric lines"
    score >lilypond "\\new Lyrics" swap subseq? verdict
    "concert LilyPond: clarinet in C, no \\transposition"
    score >lilypond-concert dup "\\key c \\major" swap subseq?
    swap "\\transposition" swap subseq? not and verdict ;

! --- MusicXML round-trip ---

:: score-spelling ( score -- seq )
    score score-voices [ voice-events ] map concat
    [ note-event? ] filter
    [ pitch>> [ step>> ] [ semi>> ] bi 2array ] map ;

! Sorted: verse 2 is authored before lyric-line adds
! verse 1, while MusicXML writes verses in number order.
:: score-lyrics ( score -- seq )
    score score-voices [ voice-events ] map concat
    [ event-lyric-marks
      [ value>> { [ verse>> ] [ text>> ] [ syllabic>> ]
                  [ extend>> ] } cleave 4array ] map ]
    map concat [ [ first ] [ second ] bi 2array ] sort-by ;

:: musicxml-check ( score -- )
    score >musicxml musicxml>notation-score :> back
    "MusicXML round-trip sounding"
    score >sounding back >sounding = verdict
    "MusicXML round-trip spelling"
    score score-spelling back score-spelling = verdict
    "MusicXML round-trip lyric syllables"
    score score-lyrics back score-lyrics = verdict
    "MusicXML round-trip transposition preserved"
    back staves>> first transposition>>
    b-flat-transposition transposition=? verdict
    "MusicXML round-trip LilyPond"
    score >lilypond back >lilypond = verdict ;

! --- emit round-trip ---

:: run-emitted ( string -- score )
    string ( -- ) eval
    "score" "emitted-score" lookup-word execute( -- score ) ;

:: emit-check ( score -- )
    score score>factor-program run-emitted :> rebuilt
    "emit round-trip sounding"
    score >sounding rebuilt >sounding = verdict
    "emit round-trip LilyPond"
    score >lilypond rebuilt >lilypond = verdict ;

! --- file outputs and MIDI readback ---

: lilypond-path ( -- path )
    "~/workspace/your_files/lyrics-transposing-demo.ly" ;

: concert-path ( -- path )
    "/tmp/lyrics-transposing-demo-concert.ly" ;

: midi-path ( -- path )
    "~/workspace/your_files/lyrics-transposing-demo.mid" ;

: expected-midi-notes ( -- seq )
    { { 60 62 64 65 67 69 71 72 72 71 69 67 65 64 62 60 }
      { 65 69 74 69 65 69 74 69 65 69 65 62 } } ;

:: midi-check ( score -- )
    score midi-path write-midi-file
    "MIDI readback concert note numbers (clarinet, vocal)"
    midi-path file>voices rest
    [ [ second ] map ] map expected-midi-notes = verdict ;

! The projection emits a fragment; the file gets a
! \version line so LilyPond compiles it without warnings.
: ly-file ( string -- string )
    "\\version \"2.24.4\"\n" swap append ;

:: write-outputs ( score -- )
    score >lilypond ly-file lilypond-path utf8 set-file-contents
    score >lilypond-concert ly-file concert-path utf8
    set-file-contents
    "wrote " write lilypond-path print
    "wrote " write concert-path print
    "wrote " write midi-path print ;

:: main ( -- )
    piece :> score
    score >lilypond print
    score validate-check
    score sounding-check
    score lilypond-check
    score musicxml-check
    score emit-check
    score midi-check
    score write-outputs ;

main
