! Dvorak String Quartet No. 12 in F major, Op. 96
! "American", IV. Finale: Vivace ma non troppo, bars
! 298-310: the fourth real-piece validation of
! music.notation, after the Turkish March, the Invention
! No. 1 and the BWV 244 chorale, and the first string
! quartet -- four parts, double stops in every part,
! divisi in the first violin, pizzicato/arco in the cello
! and an up-bow in the first violin, none of which the
! earlier pieces exercised. (No down-bow occurs in this
! excerpt; the mark exists and is unit-tested.)
!
! Source: Mutopia Project edition (maintainer Sebastien
! Manen, CC0-1.0, Mutopia-2018/01/18-2211), from the
! N. Simrock 1894 edition; composition public domain.
!   https://github.com/MutopiaProject/MutopiaProject
!   ftp/DvorakA/O96/dvorak-o96/dvorak-o96-lys/parts/
!     04_DvorakAmericanQuartet_Mvt4_Voix{1,2,3,4}.ily
! The voices below are authored in the notation DSL from
! those .ily voice bodies (relative octaves resolved,
! spelling as printed; Bb is the key signature). Every
! pitch and onset was checked against a MIDI rendering of
! the four Mutopia voices: the excerpt's pitch sequences
! and onset spacings agree part by part (the old source's
! voices drift against each other over the whole movement
! and its staccato shortens MIDI durations, so the check
! is per part and durations are the written ones). The
! expected-event tables below are that transcription in
! { onset-beats midi beats } form, ties merged.
!
! Tuning: F major, tonic anchor F4 = 4/3 under a C tonic,
! triadic table, as in the chorale. The final bar's
! first-violin double stop A3-F4 and the viola/cello low
! C patterns sit below the staff; the alto clef carries
! the viola part.
!
! Run from the repo root:
!   factor -roots=$PWD examples/dvorak-quartet-notation.factor
! Prints the LilyPond score and the MATCH verdicts:
! per-part sounding against the tables, validation clean,
! MusicXML and emit round-trips, and part extraction.
USING: accessors arrays assocs combinators eval formatting io
       kernel locals make math math.functions math.parser
       music.notation music.notation.emit
       music.notation.from-musicxml music.notation.lilypond
       music.notation.model music.notation.musicxml
       music.notation.parts music.notation.pitches
       music.notation.sounding music.notation.tuning
       parser prettyprint sequences sequences.generalizations sets sorting vocabs words ;
IN: dvorak-quartet.notation

! --- the voices, authored under an F tonic ---

: violin1-voice ( -- voice )
    f4 [ [ f5 h pp "espressivo" text-above cresc-start
           slur-start tie , barline ,
      f5 q , d5 q slur-end cresc-end , barline ,
      c5 q slur-start , a4 q tie , barline ,
      a4 q slur-end , c5 q slur-start cresc-start , barline ,
      [ c5 , a5 , ] cmn-raw chord h cresc-end slur-end
        slur-start , barline ,
      [ c5 , a5 , ] cmn-raw chord q slur-end ,
      [ d5 , f5 , ] cmn-raw chord q slur-start
        cresc-start , barline ,
      [ c5 , e5 , ] cmn-raw chord q mf ,
      [ bes4 , d5 , ] cmn-raw chord q tie , barline ,
      [ bes4 , d5 , ] cmn-raw chord q slur-end ,
      [ bes4 , d5 , ] cmn-raw chord q slur-start
        "dim." text-above , barline ,
      [ a4 , f5 , ] cmn-raw chord q ,
      [ a4 , c5 , ] cmn-raw chord q dim-start tie ,
      barline ,
      [ a4 , c5 , ] cmn-raw chord e dim-end slur-end ,
      a4 e , d5 e , a4 e slur-start , barline ,
      c5 e slur-end , f4 e piano slur-start dim-start ,
      [ c4 , a4 , ] cmn-raw chord q tie , barline ,
      [ c4 , a4 , ] cmn-raw chord q "dim." text-above ,
      [ bes3 , g4 , ] cmn-raw chord q slur-end dim-end ,
      barline ,
      [ a3 , f4 , ] cmn-raw chord e , r e ,
      c5 e. "fp" text-above up-bow , d5 s ,
    ] voice ] with-tonic stem-up ;

! The divisi lower line of bars 307-308, rests elsewhere.
: violin1-divisi-voice ( -- voice )
    f4 [ [ r h , barline , r h , barline , r h , barline ,
      r h , barline , r h , barline , r h , barline ,
      r h , barline , r h , barline , r h , barline ,
      r e , f4 q. , barline ,
      a4 e , r e , r q , barline ,
      r h , barline , r h ,
    ] voice ] with-tonic stem-down ;

! The repeated double-stop pattern of bars 298-307:
! dotted-eighth, sixteenth, eighth, eighth tied over the
! barline, then two eighths and a rest. Authored once as
! a quotation over the chord pitches.
:: pattern-bars ( pitches -- events )
    [ pitches chord e. staccato ,
      pitches chord s staccato ,
      pitches chord e staccato ,
      pitches chord e tie , barline ,
      pitches chord e staccato ,
      pitches chord e staccato ,
      pitches chord e staccato , r e , barline , ]
    cmn-raw ;

: violin2-voice ( -- voice )
    f4 [ [ f4 , a4 , ] cmn-raw pattern-bars
         [ f4 , a4 , ] cmn-raw pattern-bars
         [ f4 , a4 , ] cmn-raw pattern-bars
         [ g4 , ] cmn-raw pattern-bars
         [ f4 , a4 , ] cmn-raw pattern-bars
         [ f4 e piano slur-start , a3 e , f4 q tie ,
           barline ,
           f4 q "dim." text-above , e4 q , barline ,
           f4 e slur-end , r e ,
           [ a4 e slur-start , f4 e , a4 e slur-end , ] cmn-raw
           triplet , ] cmn-raw
         6 narray concat normalize fold-bars f voice-part boa ] with-tonic ;

: viola-voice ( -- voice )
    f4 [ [ c4 , ] cmn-raw pattern-bars
         [ c4 , ] cmn-raw pattern-bars
         [ c4 , ] cmn-raw pattern-bars
         [ bes3 , d4 , ] cmn-raw pattern-bars
         [ c4 , ] cmn-raw pattern-bars
         [ c3 , ] cmn-raw pattern-bars
         [ [ a3 e piano slur-start , f3 e , a3 e , ]
           cmn-raw triplet ,
           f3 e slur-end , r e , ] cmn-raw
         7 narray concat normalize fold-bars f voice-part boa ] with-tonic ;

: cello-voice ( -- voice )
    f4 [ [ f3 q pp arco , r q , barline ,
      f2 e pizzicato pp , r e , a2 e , c3 e , barline ,
      f3 e , r e , r q , barline ,
      f3 e cresc-start , r e , c3 e , r e , barline ,
      a2 e , r e , f2 e , r e , barline ,
      a2 e , r e , c3 e , f3 e , barline ,
      bes2 e "fz" text-above , r e , r q , barline ,
      bes2 e dim-start , r e , g2 e , bes2 e , barline ,
      c3 e dim-end , r e , r q , barline ,
      c3 e piano , r e , a2 e , f2 e , barline ,
      c2 e dim-start , r e , c3 e , r e dim-end , barline ,
      c2 e , r e , c3 e , r e , barline ,
      f2 e piano , r e , f3 e arco , f2 e ,
    ] voice ] with-tonic ;

: piece ( -- score )
    violin1-voice violin1-divisi-voice 2array treble-staff
    "Violin I" named
    violin2-voice 1array treble-staff "Violin II" named
    viola-voice 1array "alto" swap make-staff "Viola" named
    cello-voice 1array bass-staff "Violoncello" named
    4array bracket-group 1array <score>
    f4 >>tonic "major" >>mode { 2 4 } >>time
    "String Quartet No. 12, Op. 96, IV (bars 298-310)"
    score-title
    "Antonin Dvorak" score-composer
    "Op. 96" score-opus ;

! --- expected events: { onset-beats midi beats }, ties
! merged, from the Mutopia transcription ---

: violin1-expected ( -- events )
    {
      { 0 77 3 } { 3 74 1 } { 4 72 1 } { 5 69 2 }
      { 7 72 1 } { 8 72 2 } { 8 81 2 } { 10 72 1 }
      { 10 81 1 } { 11 74 1 } { 11 77 1 } { 12 72 1 }
      { 12 76 1 } { 13 70 2 } { 13 74 2 } { 15 70 1 }
      { 15 74 1 } { 16 69 1 } { 16 77 1 } { 17 69 3/2 }
      { 17 72 3/2 } { 37/2 65 3/2 } { 37/2 69 1/2 } { 19 74 1/2 }
      { 39/2 69 1/2 } { 20 69 1/2 } { 20 72 1/2 } { 41/2 65 1/2 }
      { 21 60 2 } { 21 69 2 } { 23 58 1 } { 23 67 1 }
      { 24 57 1/2 } { 24 65 1/2 } { 25 72 3/4 } { 103/4 74 1/4 }
    } ;

: violin2-expected ( -- events )
    {
      { 0 65 3/4 } { 0 69 3/4 } { 3/4 65 1/4 } { 3/4 69 1/4 }
      { 1 65 1/2 } { 1 69 1/2 } { 3/2 65 1 } { 3/2 69 1 }
      { 5/2 65 1/2 } { 5/2 69 1/2 } { 3 65 1/2 } { 3 69 1/2 }
      { 4 65 3/4 } { 4 69 3/4 } { 19/4 65 1/4 } { 19/4 69 1/4 }
      { 5 65 1/2 } { 5 69 1/2 } { 11/2 65 1 } { 11/2 69 1 }
      { 13/2 65 1/2 } { 13/2 69 1/2 } { 7 65 1/2 } { 7 69 1/2 }
      { 8 65 3/4 } { 8 69 3/4 } { 35/4 65 1/4 } { 35/4 69 1/4 }
      { 9 65 1/2 } { 9 69 1/2 } { 19/2 65 1 } { 19/2 69 1 }
      { 21/2 65 1/2 } { 21/2 69 1/2 } { 11 65 1/2 } { 11 69 1/2 }
      { 12 67 3/4 } { 51/4 67 1/4 } { 13 67 1/2 } { 27/2 67 1 }
      { 29/2 67 1/2 } { 15 67 1/2 } { 16 65 3/4 } { 16 69 3/4 }
      { 67/4 65 1/4 } { 67/4 69 1/4 } { 17 65 1/2 } { 17 69 1/2 }
      { 35/2 65 1 } { 35/2 69 1 } { 37/2 65 1/2 } { 37/2 69 1/2 }
      { 19 65 1/2 } { 19 69 1/2 } { 20 65 1/2 } { 41/2 57 1/2 }
      { 21 65 2 } { 23 64 1 } { 24 65 1/2 } { 25 69 1/3 }
      { 76/3 65 1/3 } { 77/3 69 1/3 }
    } ;

: viola-expected ( -- events )
    {
      { 0 60 3/4 } { 3/4 60 1/4 } { 1 60 1/2 } { 3/2 60 1 }
      { 5/2 60 1/2 } { 3 60 1/2 } { 4 60 3/4 } { 19/4 60 1/4 }
      { 5 60 1/2 } { 11/2 60 1 } { 13/2 60 1/2 } { 7 60 1/2 }
      { 8 60 3/4 } { 35/4 60 1/4 } { 9 60 1/2 } { 19/2 60 1 }
      { 21/2 60 1/2 } { 11 60 1/2 } { 12 58 3/4 } { 12 62 3/4 }
      { 51/4 58 1/4 } { 51/4 62 1/4 } { 13 58 1/2 } { 13 62 1/2 }
      { 27/2 58 1 } { 27/2 62 1 } { 29/2 58 1/2 } { 29/2 62 1/2 }
      { 15 58 1/2 } { 15 62 1/2 } { 16 60 3/4 } { 67/4 60 1/4 }
      { 17 60 1/2 } { 35/2 60 1 } { 37/2 60 1/2 } { 19 60 1/2 }
      { 20 48 3/4 } { 83/4 48 1/4 } { 21 48 1/2 } { 43/2 48 1 }
      { 45/2 48 1/2 } { 23 48 1/2 } { 24 57 1/3 } { 73/3 53 1/3 }
      { 74/3 57 1/3 } { 25 53 1/2 }
    } ;

: cello-expected ( -- events )
    {
      { 0 53 1 } { 2 41 1/2 } { 3 45 1/2 } { 7/2 48 1/2 }
      { 4 53 1/2 } { 6 53 1/2 } { 7 48 1/2 } { 8 45 1/2 }
      { 9 41 1/2 } { 10 45 1/2 } { 11 48 1/2 } { 23/2 53 1/2 }
      { 12 46 1/2 } { 14 46 1/2 } { 15 43 1/2 } { 31/2 46 1/2 }
      { 16 48 1/2 } { 18 48 1/2 } { 19 45 1/2 } { 39/2 41 1/2 }
      { 20 36 1/2 } { 21 48 1/2 } { 22 36 1/2 } { 23 48 1/2 }
      { 24 41 1/2 } { 25 53 1/2 } { 51/2 41 1/2 }
    } ;

! --- checks ---

! Sounding ratio to nearest MIDI number; A4 sounds at
! ratio 5/3 under the F anchor, so 69 anchors there.
:: ratio>midi ( ratio -- midi )
    ratio 5/3 / >float log 2 log / 12 * 69 + round
    >integer ;

:: sounding-midi ( score -- events )
    score >sounding [ first3 :> beats :> ratio :> onset
        onset ratio ratio>midi beats 3array ] map ;

: by-onset-midi ( events -- events' )
    [ [ first ] [ second ] bi 2array ] sort-by ;

:: compare ( name actual expected -- )
    actual by-onset-midi :> got
    expected by-onset-midi :> want
    got want = [
        name write ": MATCH (" write
        got length number>string write " events)" print
    ] [
        name write ": MISMATCH got " write
        got length number>string write " want " write
        want length number>string print
        "  only in notation: " write got want diff .
        "  only in expected: " write want got diff .
    ] if ;

:: verdict ( label ok? -- )
    label write ": " write ok? "MATCH" "DIFFER" ? print ;

DEFER: event-pitches

:: event-pitches ( event -- pitches )
    {
        { [ event note-event? ] [ event pitch>> 1array ] }
        { [ event chord-event? ]
          [ event heads>> [ pitch>> ] map ] }
        [ { } ]
    } cond ;

: score-spelling ( score -- triples )
    score-voices [ bars>> [ events>> ] map concat ] map concat
    [ event-pitches ] map concat
    [ { [ step>> ] [ semi>> ] [ ratio>> ] } cleave 3array ]
    map sort ;

! Mark kinds with ties counted once per event: an
! event-level chord tie exports as a tie on every head
! and imports back as per-head ties (by design in
! from-musicxml), so per-head counting would differ.
:: (event-mark-kinds) ( event -- kinds )
    event dup note-event? swap rest-event? or
    event chord-event? or [
        event marks>> [ kind>> ] map :> kinds!
        event chord-event? [
            kinds event heads>> [ marks>> ] map concat
            [ kind>> "tie" = not ] filter [ kind>> ] map
            append kinds!
            event heads>> [ marks>> "tie" has-mark? ] any?
            event marks>> "tie" has-mark? not and [
                kinds "tie" suffix kinds!
            ] when
        ] when
        kinds
    ] [ { } ] if ;

: score-mark-kinds ( score -- kinds )
    score-voices [ bars>> [ events>> ] map concat ] map concat
    [ (event-mark-kinds) ] map concat sort ;

:: part-check ( index name expected -- )
    name piece index extract-part sounding-midi expected
    compare ;

:: main ( -- )
    piece >lilypond print nl
    0 "Violin I" violin1-expected part-check
    1 "Violin II" violin2-expected part-check
    2 "Viola" viola-expected part-check
    3 "Violoncello" cello-expected part-check
    "validation" piece validate-score
    [ severity>> "error" = ] filter empty? verdict
    piece :> orig
    orig >musicxml musicxml>notation-score :> back
    "MusicXML sounding"
    orig >sounding back >sounding = verdict
    "MusicXML spelling"
    orig score-spelling back score-spelling = verdict
    "MusicXML marks"
    orig score-mark-kinds back score-mark-kinds = verdict
    orig score>factor-program :> program
    program ( -- ) eval
    "score" "emitted-score" lookup-word
    execute( -- score ) :> emitted
    "emit sounding"
    orig >sounding emitted >sounding = verdict
    "emit idempotent"
    program emitted score>factor-program = verdict
    "parts"
    orig score-part-names
    { "Violin I" "Violin II" "Viola" "Violoncello" } =
    verdict
    "ensemble grouping"
    back staves>> first dup ensemble-group?
    swap dup delimiter>> "bracket" =
    swap barline?>> and and verdict ;

MAIN: main
