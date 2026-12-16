! 夜の窓辺: an original quiet piano
! piece composed collaboratively in the composition
! notebook examples/night-piece-notebook.md, which
! records the choices: motive A in F major chosen over
! D-minor and A-minor/septimal ideas, then the D-minor
! middle section chosen over a Bb-major augmentation.
! Form A (8 bars, F major) -- B (8, D minor, the motive
! shifted down two scale steps and answered by its
! diatonic inversion) -- A' (8, varied return: prall
! and turn ornaments, a higher climax, arpeggiated
! left hand) -- coda (4, the motive tail augmented
! under a ritardando, final resonance bar). 3/4,
! quarter = 56, pp throughout with small hairpins.
!
! Tuning: F tonic, septimal table. Whole-piece
! analysis (97 sonorities): septimal mean deviation
! 1.41 cents and triadic 1.48, both with 19/29 exact
! triads; meantone 3.72 (max 10.75), fifth-chain
! 5.69. The two leading tables differ only on the
! B naturals of bar 14 (7/5 above the tonic in
! septimal, 45/32 in triadic), where septimal puts
! the third of the G-major chord closer to 5/4
! (63/50 against 81/64), so septimal is adopted and
! the score is authored under it: model ratios, MIDI
! pitch bends and notebook audio all agree. The
! remaining comma placement is the dominant chord of
! bar 4, whose G sits a syntonic comma low in both
! tables (harmony-check info).
!
! Run from the repo root:
!   factor -roots=$PWD examples/night-piece.factor
! Prints the LilyPond score, validation, harmony-check
! findings and the per-table tuning analysis, and
! writes night-piece-ji.mid (just-intonation MIDI with
! pitch bends and the performance layer) to the cwd.
USING: accessors arrays combinators formatting io
       io.encodings.utf8 io.files kernel locals make math
       math.parser
       music.notation music.notation.analysis
       music.notation.forms music.notation.harmony
       music.notation.lilypond music.notation.midi
       music.notation.model music.notation.pitches
       music.notation.tuning sequences ;
IN: night-piece

! --- A section, bars 1-8: the chosen motive and answer ---
: a-right ( -- voice )
    [ a4 q pp slur-start 1/4 56 metronome
      "A" rehearsal-mark , c5 h , barline ,
      bes4 q , a4 q , g4 q , barline ,
      a4 q , f4 q , a4 q , barline ,
      c5 h. slur-end , barline ,
      a4 q piano slur-start cresc-start , c5 q , d5 q ,
      barline ,
      c5 q , bes4 q , a4 q cresc-end , barline ,
      bes4 q dim-start , a4 q , g4 q , barline ,
      f4 h. dim-end pp slur-end , ] voice ;

: a-left ( -- voice )
    [ f2 q pedal-start , [ a2 , c3 , ] cmn-raw chord e ,
      [ a2 , c3 , ] cmn-raw chord e ,
      [ f3 , a3 , ] cmn-raw chord q pedal-end , barline ,
      bes2 q pedal-start , [ d3 , f3 , ] cmn-raw chord e ,
      [ d3 , f3 , ] cmn-raw chord e ,
      [ f3 , bes3 , ] cmn-raw chord q pedal-end , barline ,
      f2 q pedal-start , [ a2 , c3 , ] cmn-raw chord e ,
      [ a2 , c3 , ] cmn-raw chord e ,
      [ f3 , a3 , ] cmn-raw chord q pedal-end , barline ,
      c2 q pedal-start , [ e3 , g3 , ] cmn-raw chord e ,
      [ e3 , g3 , ] cmn-raw chord e ,
      [ c3 , e3 , ] cmn-raw chord q pedal-end , barline ,
      f2 q pedal-start , [ a2 , c3 , ] cmn-raw chord e ,
      [ a2 , c3 , ] cmn-raw chord e ,
      [ f3 , a3 , ] cmn-raw chord q pedal-end , barline ,
      bes2 q pedal-start , [ d3 , f3 , ] cmn-raw chord e ,
      [ d3 , f3 , ] cmn-raw chord e ,
      [ f3 , bes3 , ] cmn-raw chord q pedal-end , barline ,
      g2 q pedal-start , [ bes2 , d3 , ] cmn-raw chord e ,
      [ bes2 , d3 , ] cmn-raw chord e ,
      [ d3 , g3 , ] cmn-raw chord q pedal-end , barline ,
      f2 q pedal-start , [ a2 , c3 , ] cmn-raw chord h
      pedal-end , ] voice ;

! --- B section, bars 9-16: D minor. The right hand is
! the motive (stated with b natural, since diatonic
! moves carry the alter with the step) shifted down
! two scale steps, then answered by its diatonic
! inversion about a4; written out explicitly here so
! the score source reads as played. ---
: b-right ( -- voice )
    [ f4 q pp slur-start "B" rehearsal-mark , a4 h ,
      barline ,
      g4 q , f4 q , e4 q , barline ,
      f4 q , d4 q , f4 q , barline ,
      a4 h. slur-end , barline ,
      a4 q pp slur-start , f4 h , barline ,
      g4 q , a4 q , b4 q , barline ,
      a4 q , c5 q , a4 q , barline ,
      f4 h. slur-end , ] voice ;

: b-left ( -- voice )
    [ d2 q pedal-start , [ f3 , a3 , ] cmn-raw chord e ,
      [ f3 , a3 , ] cmn-raw chord e ,
      [ d3 , f3 , ] cmn-raw chord q pedal-end , barline ,
      g2 q pedal-start , [ bes2 , d3 , ] cmn-raw chord e ,
      [ bes2 , d3 , ] cmn-raw chord e ,
      [ d3 , g3 , ] cmn-raw chord q pedal-end , barline ,
      d2 q pedal-start , [ f3 , a3 , ] cmn-raw chord e ,
      [ f3 , a3 , ] cmn-raw chord e ,
      [ d3 , f3 , ] cmn-raw chord q pedal-end , barline ,
      a2 q pedal-start , [ cis3 , e3 , ] cmn-raw chord e ,
      [ cis3 , e3 , ] cmn-raw chord e ,
      [ e3 , a3 , ] cmn-raw chord q pedal-end , barline ,
      d2 q pedal-start , [ f3 , a3 , ] cmn-raw chord e ,
      [ f3 , a3 , ] cmn-raw chord e ,
      [ d3 , f3 , ] cmn-raw chord q pedal-end , barline ,
      g2 q pedal-start , [ b2 , d3 , ] cmn-raw chord e ,
      [ b2 , d3 , ] cmn-raw chord e ,
      [ d3 , g3 , ] cmn-raw chord q pedal-end , barline ,
      f2 q pedal-start , [ a2 , c3 , ] cmn-raw chord e ,
      [ a2 , c3 , ] cmn-raw chord e ,
      [ f3 , a3 , ] cmn-raw chord q pedal-end , barline ,
      d2 q pedal-start , [ f3 , a3 , ] cmn-raw chord h
      pedal-end , ] voice ;

! --- A' section, bars 17-24: varied return. Ornaments
! on the held notes, eighth-note filling in the
! descent, a higher climax (f5) in the answer, and
! the left hand arpeggiated in eighths. ---
: reprise-right ( -- voice )
    [ a4 q pp slur-start "A'" rehearsal-mark ,
      c5 h prall , barline ,
      bes4 e , a4 e , g4 q , bes4 q , barline ,
      a4 q , f4 e , g4 e , a4 q , barline ,
      c5 h. turn slur-end , barline ,
      a4 q piano slur-start cresc-start , c5 q , d5 q ,
      barline ,
      f5 q cresc-end , d5 q , c5 q , barline ,
      bes4 q dim-start , a4 q , g4 q , barline ,
      f4 h. dim-end pp slur-end , ] voice ;

: reprise-left ( -- voice )
    [ f2 e pedal-start , c3 , a3 , c4 , a3 , f3 e
      pedal-end , barline ,
      bes2 e pedal-start , f3 , bes3 , d4 , bes3 , f3 e
      pedal-end , barline ,
      f2 e pedal-start , c3 , a3 , c4 , a3 , f3 e
      pedal-end , barline ,
      c2 e pedal-start , g2 , e3 , g3 , e3 , c3 e
      pedal-end , barline ,
      f2 e pedal-start , c3 , a3 , f3 , c4 , a3 e
      pedal-end , barline ,
      bes2 e pedal-start , d3 , f3 , bes3 , d4 , bes3 e
      pedal-end , barline ,
      g2 e pedal-start , d3 , g3 , bes3 , d4 , bes3 e
      pedal-end , barline ,
      f2 e pedal-start , c3 e , a3 h pedal-end , ]
    voice ;

! --- Coda, bars 25-28: the motive tail (a-g-f)
! augmented to dotted halves under a ritardando, a
! fermata on the tonic, and a final resonance bar. ---
: coda-right ( -- voice )
    [ a4 h. pp slur-start ritardando
      "Coda" rehearsal-mark , barline ,
      g4 h. , barline ,
      f4 h. fermata slur-end , barline ,
      spacer h. ritardando-end , ] voice ;

: coda-left ( -- voice )
    [ f2 q pedal-start , [ c3 , f3 , ] cmn-raw chord h
      pedal-end , barline ,
      g2 q pedal-start , [ bes2 , d3 , ] cmn-raw chord h
      pedal-end , barline ,
      f2 q pedal-start , [ c3 , f3 , ] cmn-raw chord h
      fermata , barline ,
      [ f2 , a2 , c3 , f3 , ] cmn-raw chord h. pp
      pedal-end , ] voice ;

: right-hand ( -- voice )
    a-right b-right voice-append
    reprise-right voice-append
    coda-right voice-append ;

: left-hand ( -- voice )
    a-left b-left voice-append
    reprise-left voice-append
    coda-left voice-append ;

: piece ( -- score )
    f4 [ septimal-tuning [
        right-hand 1array treble-staff
        left-hand 1array bass-staff
        2array piano-staff 1array <score>
        f4 >>tonic "major" >>mode "septimal" >>tuning-name
        { 3 4 } >>time
        "夜の窓辺" score-title
    ] with-tuning ] with-tonic ;

:: print-analysis ( analysis -- )
    analysis name>> analysis sonorities>> length
    analysis exact-triads>> analysis triads>>
    analysis exact-sevenths>> analysis sevenths>>
    analysis mean-deviation>> >float
    analysis max-deviation>> >float
    "%s: sonorities %d, exact triads %d/%d, exact sevenths %d/%d, mean %.2f cents, max %.2f\n"
    printf ;

:: main ( -- )
    piece :> score
    score >lilypond print
    score validate-score :> issues
    "validate errors: " write
    issues [ severity>> "error" = ] count
    number>string write ", warnings: " write
    issues [ severity>> "warning" = ] count
    number>string print
    issues [| issue |
        issue severity>> issue kind>> issue bar>>
        issue message>>
        "  %s %s bar %d: %s\n" printf
    ] each
    score harmony-check :> findings
    findings harmony-verdict print
    findings [| finding |
        finding kind>> finding severity>> finding bar>>
        finding beat>> >float finding message>>
        "  %s (%s) bar %d beat %.2f: %s\n" printf
    ] each
    score harmony-tuning-summary [ print-analysis ] each
    score "night-piece-ji.mid" write-midi-file
    "wrote night-piece-ji.mid" print ;
MAIN: main
