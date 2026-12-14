! Bach chorale "O Haupt voll Blut und Wunden" (Passion
! Chorale, Matthaeus-Passion BWV 244, No. 62 in the
! Peters numbering used by the source): the third
! real-piece validation of music.notation, after the
! Turkish March and the Invention No. 1. Four-part
! hymn style, 4/4 with a quarter pickup, two lyric
! verses on the soprano.
!
! Source: Mutopia Project edition by dwb, from Edition
! Peters, LilyPond and MIDI files
!   https://www.mutopiaproject.org/ftp/BachJS/O_Haupt_voll_Blut/O_Haupt_voll_Blut.ly
!   https://www.mutopiaproject.org/ftp/BachJS/O_Haupt_voll_Blut/O_Haupt_voll_Blut.mid
! The typeset edition is placed in the public domain by
! the typesetter (Mutopia-2013/03/22-107); composition
! and hymn text are public domain. The voices below are
! authored in the notation DSL from the .ly voice bodies
! (relative octaves resolved, spelling and fermatas as
! printed), and checked note for note against the MIDI:
! soprano+alto agree exactly (125 events); tenor+bass
! agree except three unison overlaps the source MIDI
! merges into one note (bass d8 under tenor d4 in the
! pickup, and the same figure twice more), so the
! written 255 events sound as 252 in the source MIDI.
! The source attaches the lyrics to the bass voice; here
! both verses sit on the soprano melody they belong to.
! Each verse has 52 syllables for the soprano's 57
! notes: five untied melismas on the eighth-note pairs
! (bars 3, 7, 9, 11, 13 in source numbering), written
! with the lyric-line "_" continuation slot this piece
! prompted, hyphenation as printed (the
! source's "ge- bund -- den" is read as three syllables
! ge-bund-den).
!
! Tuning: the chorale is in D minor (one flat), but the
! tonic context is F, the relative major, with triadic
! tuning anchored at F4 = 4/3 (its ratio under a C
! tonic). Chorale harmony is the just-intonation test:
! under an F tonic the final F-major triad is exact
! (F A C = 1 : 5/4 : 3/2), the D-minor tonic chord is
! exact (D F A = 1 : 6/5 : 3/2), and the A-major
! dominant is exact (A Cis E = 1 : 5/4 : 3/2). Under a
! D tonic instead, C natural would take the table's
! harmonic seventh 7/4 and the final chord would not
! close. The score tonic/mode is therefore F major,
! whose key signature is the same one flat; the piece
! is in D minor. Comma placement: D 20/9, E 5/2,
! G 40/27, A 5/3, Bes 16/9, B 256/135, Cis 25/12,
! Fis 25/18, Ees 64/27 (all relative to C4 = 1).
! The MIDI anchor is A4 = 440 exactly (A ratio 5/3,
! reference ratio of A4 under the same anchor).
!
! Fermatas stand at the eight phrase ends, in soprano
! and bass as printed. The performance layer stretches
! each fermata note twofold and shifts the rest of the
! score; the MIDI readback comparison accounts for
! that, while the notation sounding comparison stays at
! the written 255 events.
!
! Run from the repo root:
!   factor -roots=$PWD examples/bach-chorale-notation.factor
! Prints the LilyPond score, the MATCH verdicts and the
! fermata-chord ratio analysis, and writes
! bach-chorale-ji.mid and bach-chorale-emitted.factor
! in the current directory.
USING: accessors arrays assocs combinators eval io
       io.encodings.utf8 io.files kernel locals make math
       math.parser music.midi music.notation
       music.notation.emit music.notation.from-musicxml
       music.notation.lilypond music.notation.midi
       music.notation.model music.notation.musicxml
       music.notation.pitches music.notation.sounding
       music.notation.tuning prettyprint sequences sequences.generalizations sets sorting
       splitting vocabs words ;
IN: bach-chorale.notation

! --- the voices, authored under an F tonic ---

: verse-one ( -- syllables )
    {
      "O" "Haupt" "voll" "Blut" "und" "Wun-"
      "-den," "voll" "Schmerz" "und" "vol-_" "_"
      "-ler" "Hohn!" "O" "Haupt," "zu" "Spott"
      "ge-" "-bund-" "-den" "mit" "ei-" "-ner"
      "Dor-_" "_" "-nen-" "-kron!" "O" "Haupt,_"
      "_" "sonst" "schön" "ge-" "-zie-" "-ret"
      "mit" "höch-" "-ster" "Ehr'_" "_" "und"
      "Zier," "jetzt" "a-_" "_" "-ber" "hoch"
      "schimp-" "-fi-" "-ret:" "ge-" "-grüs-" "-set"
      "seist" "du" "mir!"
    } ;

: verse-two ( -- syllables )
    {
      "Du" "ed-" "-les" "An-" "-ge-" "-Sich-"
      "-te," "vor" "dem" "sonst" "schrickt_" "_"
      "und" "scheut" "das" "gros-" "-se" "Welt-"
      "-ge-" "-rich-" "-te," "wie" "bist" "du"
      "so_" "_" "be-" "-speit!" "Wie" "bist_"
      "_" "du" "so" "er-" "-blei-" "-chet,"
      "wer" "hat" "dein" "Au-_" "_" "-gen-"
      "-licht," "dem" "sonst_" "_" "kein" "Licht"
      "niet" "glei-" "-chet," "so" "schänd-" "-lich"
      "zu-" "-ge-" "-richt't?"
    } ;

: soprano-voice ( -- voice )
    f4 [ [ a4 q , barline ,
      d5 , c5 , bes4 , a4 , barline ,
      g4 h , a4 q fermata , e5 , barline ,
      f5 , f5 , e5 e , d5 , e5 q , barline ,
      d5 h. fermata , a4 q , barline ,
      d5 , c5 , bes4 , a4 , barline ,
      g4 h , a4 q fermata , e5 , barline ,
      f5 , f5 , e5 e , d5 , e5 q , barline ,
      d5 h. fermata , f5 q , barline ,
      e5 e , d5 , c5 q , d5 , e5 , barline ,
      f5 h , f5 q fermata , c5 , barline ,
      d5 , c5 , bes4 e , a4 , bes4 q , barline ,
      a4 h. fermata , f5 q forced-accidental , barline ,
      e5 e , f5 , g5 q , f5 , e5 , barline ,
      d5 h , e5 q fermata , a4 , barline ,
      bes4 , a4 , g4 , c5 , barline ,
      a4 h. fermata ,
    ] voice ] with-tonic stem-up
    verse-one lyric-line
    2 verse-two lyric-line-verse ;

: alto-voice ( -- voice )
    f4 [ [ f4 q , barline ,
      f4 e , g4 , a4 q , d4 e , e4 , f4 q , barline ,
      f4 , e4 , f4 , a4 , barline ,
      a4 , a4 , a4 , a4 e , g4 , barline ,
      f4 h. , f4 q , barline ,
      f4 e , g4 , a4 q , d4 e , e4 , f4 q , barline ,
      f4 , e4 , f4 , a4 , barline ,
      a4 , a4 , a4 , a4 e , g4 , barline ,
      f4 h. , a4 q , barline ,
      g4 , g4 e , f4 , f4 q , bes4 , barline ,
      bes4 , a4 e , g4 , a4 q , a4 , barline ,
      a4 e , g4 , a4 q , g4 e , fis4 , g4 q , barline ,
      fis4 h. , g4 q , barline ,
      g4 , c5 , c5 , c5 , barline ,
      c5 , b4 , c5 , f4 e , e4 , barline ,
      d4 , e4 , f4 q , f4 , e4 , barline ,
      f4 h. ,
    ] voice ] with-tonic stem-down ;

: tenor-voice ( -- voice )
    f4 [ [ d4 q , barline ,
      d4 e , e4 , f4 q , g4 , c4 , barline ,
      d4 , c4 , c4 , e4 , barline ,
      e4 , d4 , d4 , cis4 , barline ,
      a3 h. , d4 q , barline ,
      d4 e , e4 , f4 q , g4 , c4 , barline ,
      d4 , c4 , c4 , e4 , barline ,
      e4 , d4 , d4 , cis4 , barline ,
      a3 h. , d4 e , c4 forced-accidental , barline ,
      bes3 q , c4 , c4 , bes3 e , c4 , barline ,
      d4 q , c4 e , bes3 , c4 q , f4 e , ees4 , barline ,
      d4 q , d4 , d4 , d4 , barline ,
      d4 h. , d4 q , barline ,
      c4 e , d4 , e4 q , f4 , g4 , barline ,
      a4 , g4 , g4 , c4 , barline ,
      bes3 , c4 , c4 e , bes3 s , a3 , g3 e , c4 , barline ,
      c4 h. ,
    ] voice ] with-tonic stem-up ;

: bass-voice ( -- voice )
    f4 [ [ d4 e , c4 , barline ,
      bes3 q , a3 , g3 , f3 , barline ,
      bes2 , c3 , f3 fermata , cis3 , barline ,
      d3 e , e3 , f3 , g3 , a3 q , a2 , barline ,
      d3 h. fermata , d4 e , c4 , barline ,
      bes3 q , a3 , g3 , f3 , barline ,
      bes2 , c3 , f3 fermata , cis3 , barline ,
      d3 e , e3 , f3 , g3 , a3 q , a2 , barline ,
      d3 h. fermata , d3 q , barline ,
      g3 , a3 , bes3 e , a3 , g3 q , barline ,
      f3 h , f3 q fermata , f3 , barline ,
      bes3 , fis3 , g3 , g2 , barline ,
      d3 h. fermata , b2 q , barline ,
      c3 , c4 e , b3 , a3 q , g3 , barline ,
      f3 , g3 , c3 fermata , f3 , barline ,
      g3 , a3 e , bes3 , c4 q , c3 , barline ,
      f3 h. fermata ,
    ] voice ] with-tonic stem-down ;

: piece ( -- score )
    soprano-voice alto-voice 2array treble-staff
    tenor-voice bass-voice 2array bass-staff 2array
    "ChoirStaff" swap make-staff-group 1array <score>
    f4 >>tonic "major" >>mode { 4 4 } >>time
    1/4 pickup
    "O Haupt voll Blut und Wunden" score-title
    "Johann Sebastian Bach" score-composer
    "BWV 244" score-opus ;

! --- expected events from the source data: { start midi
! dur } ticks at 384 per quarter, per bar (bar 0 is the
! pickup) ---

: soprano-bars ( -- bars )
    {
      { { 0 69 384 } }  ! 0
      { { 0 74 384 } { 384 72 384 } { 768 70 384 } { 1152 69 384 } }  ! 1
      { { 0 67 768 } { 768 69 384 } { 1152 76 384 } }  ! 2
      { { 0 77 384 } { 384 77 384 } { 768 76 192 } { 960 74 192 } { 1152 76 384 } }  ! 3
      { { 0 74 1152 } { 1152 69 384 } }  ! 4
      { { 0 74 384 } { 384 72 384 } { 768 70 384 } { 1152 69 384 } }  ! 5
      { { 0 67 768 } { 768 69 384 } { 1152 76 384 } }  ! 6
      { { 0 77 384 } { 384 77 384 } { 768 76 192 } { 960 74 192 } { 1152 76 384 } }  ! 7
      { { 0 74 1152 } { 1152 77 384 } }  ! 8
      { { 0 76 192 } { 192 74 192 } { 384 72 384 } { 768 74 384 } { 1152 76 384 } }  ! 9
      { { 0 77 768 } { 768 77 384 } { 1152 72 384 } }  ! 10
      { { 0 74 384 } { 384 72 384 } { 768 70 192 } { 960 69 192 } { 1152 70 384 } }  ! 11
      { { 0 69 1152 } { 1152 77 384 } }  ! 12
      { { 0 76 192 } { 192 77 192 } { 384 79 384 } { 768 77 384 } { 1152 76 384 } }  ! 13
      { { 0 74 768 } { 768 76 384 } { 1152 69 384 } }  ! 14
      { { 0 70 384 } { 384 69 384 } { 768 67 384 } { 1152 72 384 } }  ! 15
      { { 0 69 1152 } }  ! 16
    } ;

: alto-bars ( -- bars )
    {
      { { 0 65 384 } }  ! 0
      { { 0 65 192 } { 192 67 192 } { 384 69 384 } { 768 62 192 } { 960 64 192 } { 1152 65 384 } }  ! 1
      { { 0 65 384 } { 384 64 384 } { 768 65 384 } { 1152 69 384 } }  ! 2
      { { 0 69 384 } { 384 69 384 } { 768 69 384 } { 1152 69 192 } { 1344 67 192 } }  ! 3
      { { 0 65 1152 } { 1152 65 384 } }  ! 4
      { { 0 65 192 } { 192 67 192 } { 384 69 384 } { 768 62 192 } { 960 64 192 } { 1152 65 384 } }  ! 5
      { { 0 65 384 } { 384 64 384 } { 768 65 384 } { 1152 69 384 } }  ! 6
      { { 0 69 384 } { 384 69 384 } { 768 69 384 } { 1152 69 192 } { 1344 67 192 } }  ! 7
      { { 0 65 1152 } { 1152 69 384 } }  ! 8
      { { 0 67 384 } { 384 67 192 } { 576 65 192 } { 768 65 384 } { 1152 70 384 } }  ! 9
      { { 0 70 384 } { 384 69 192 } { 576 67 192 } { 768 69 384 } { 1152 69 384 } }  ! 10
      { { 0 69 192 } { 192 67 192 } { 384 69 384 } { 768 67 192 } { 960 66 192 } { 1152 67 384 } }  ! 11
      { { 0 66 1152 } { 1152 67 384 } }  ! 12
      { { 0 67 384 } { 384 72 384 } { 768 72 384 } { 1152 72 384 } }  ! 13
      { { 0 72 384 } { 384 71 384 } { 768 72 384 } { 1152 65 192 } { 1344 64 192 } }  ! 14
      { { 0 62 192 } { 192 64 192 } { 384 65 384 } { 768 65 384 } { 1152 64 384 } }  ! 15
      { { 0 65 1152 } }  ! 16
    } ;

: tenor-bars ( -- bars )
    {
      { { 0 62 384 } }  ! 0
      { { 0 62 192 } { 192 64 192 } { 384 65 384 } { 768 67 384 } { 1152 60 384 } }  ! 1
      { { 0 62 384 } { 384 60 384 } { 768 60 384 } { 1152 64 384 } }  ! 2
      { { 0 64 384 } { 384 62 384 } { 768 62 384 } { 1152 61 384 } }  ! 3
      { { 0 57 1152 } { 1152 62 384 } }  ! 4
      { { 0 62 192 } { 192 64 192 } { 384 65 384 } { 768 67 384 } { 1152 60 384 } }  ! 5
      { { 0 62 384 } { 384 60 384 } { 768 60 384 } { 1152 64 384 } }  ! 6
      { { 0 64 384 } { 384 62 384 } { 768 62 384 } { 1152 61 384 } }  ! 7
      { { 0 57 1152 } { 1152 62 192 } { 1344 60 192 } }  ! 8
      { { 0 58 384 } { 384 60 384 } { 768 60 384 } { 1152 58 192 } { 1344 60 192 } }  ! 9
      { { 0 62 384 } { 384 60 192 } { 576 58 192 } { 768 60 384 } { 1152 65 192 } { 1344 63 192 } }  ! 10
      { { 0 62 384 } { 384 62 384 } { 768 62 384 } { 1152 62 384 } }  ! 11
      { { 0 62 1152 } { 1152 62 384 } }  ! 12
      { { 0 60 192 } { 192 62 192 } { 384 64 384 } { 768 65 384 } { 1152 67 384 } }  ! 13
      { { 0 69 384 } { 384 67 384 } { 768 67 384 } { 1152 60 384 } }  ! 14
      { { 0 58 384 } { 384 60 384 } { 768 60 192 } { 960 58 96 } { 1056 57 96 } { 1152 55 192 } { 1344 60 192 } }  ! 15
      { { 0 60 1152 } }  ! 16
    } ;

: bass-bars ( -- bars )
    {
      { { 0 62 192 } { 192 60 192 } }  ! 0
      { { 0 58 384 } { 384 57 384 } { 768 55 384 } { 1152 53 384 } }  ! 1
      { { 0 46 384 } { 384 48 384 } { 768 53 384 } { 1152 49 384 } }  ! 2
      { { 0 50 192 } { 192 52 192 } { 384 53 192 } { 576 55 192 } { 768 57 384 } { 1152 45 384 } }  ! 3
      { { 0 50 1152 } { 1152 62 192 } { 1344 60 192 } }  ! 4
      { { 0 58 384 } { 384 57 384 } { 768 55 384 } { 1152 53 384 } }  ! 5
      { { 0 46 384 } { 384 48 384 } { 768 53 384 } { 1152 49 384 } }  ! 6
      { { 0 50 192 } { 192 52 192 } { 384 53 192 } { 576 55 192 } { 768 57 384 } { 1152 45 384 } }  ! 7
      { { 0 50 1152 } { 1152 50 384 } }  ! 8
      { { 0 55 384 } { 384 57 384 } { 768 58 192 } { 960 57 192 } { 1152 55 384 } }  ! 9
      { { 0 53 768 } { 768 53 384 } { 1152 53 384 } }  ! 10
      { { 0 58 384 } { 384 54 384 } { 768 55 384 } { 1152 43 384 } }  ! 11
      { { 0 50 1152 } { 1152 47 384 } }  ! 12
      { { 0 48 384 } { 384 60 192 } { 576 59 192 } { 768 57 384 } { 1152 55 384 } }  ! 13
      { { 0 53 384 } { 384 55 384 } { 768 48 384 } { 1152 53 384 } }  ! 14
      { { 0 55 384 } { 384 57 192 } { 576 58 192 } { 768 60 384 } { 1152 48 384 } }  ! 15
      { { 0 53 1152 } }  ! 16
    } ;


! --- comparison machinery (as in the Invention example) ---

:: expected-events ( bars -- events )
    bars [| bar-events index |
        bar-events [| event |
            event first3 :> dur :> midi :> start
            index 0 = [ 0 ] [ 384 index 1 - 1536 * + ] if :> base
            base start + midi dur 3array
        ] map
    ] map-index concat ;

TUPLE: walk-state onset results pending ;

:: record-pitch ( state midi ticks tied? -- )
    midi state pending>> at [
        :> index
        index state results>> nth :> event
        event third ticks + 2 event set-nth
        midi state pending>> delete-at
        tied? [ index midi state pending>> set-at ] when
    ] [
        state onset>> midi ticks 3array state results>> push
        tied? [
            state results>> length 1 - midi
            state pending>> set-at
        ] when
    ] if* ;

:: event-ticks ( event -- ticks ) event duration>> 1536 * ;

:: walk-event ( state event -- )
    {
        { [ event note-event? ]
          [ state event pitch>> semi>> 60 +
            event event-ticks
            event marks>> "tie" has-mark? record-pitch
            state dup onset>> event event-ticks + >>onset drop ] }
        { [ event chord-event? ]
          [ event heads>> [| head |
                state head pitch>> semi>> 60 +
                event event-ticks
                head marks>> "tie" has-mark?
                event marks>> "tie" has-mark? or record-pitch
            ] each
            state dup onset>> event event-ticks + >>onset drop ] }
        { [ event rest-event? ]
          [ state dup onset>> event event-ticks + >>onset drop ] }
        [ ]
    } cond ;

:: voice-events ( voice -- events )
    0 V{ } clone H{ } clone walk-state boa :> state
    voice bars>> [ events>> ] map concat
    [ state swap walk-event ] each
    state results>> >array ;

: by-onset-midi ( events -- events' )
    [ [ first ] [ second ] bi 2array ] sort-by ;

:: compare ( name actual expected -- )
    actual by-onset-midi :> got
    expected by-onset-midi :> want
    got want = [
        name write ": MATCH (" write got length number>string write
        " events)" print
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

: score-mark-kinds ( score -- kinds )
    score-voices [ bars>> [ events>> ] map concat ] map concat
    [ dup note-event? over rest-event? or over chord-event?
      or [ [ marks>> ] [ dup chord-event?
        [ heads>> [ marks>> ] map concat ] [ drop { } ] if ]
      bi append ] [ drop { } ] if ]
    map concat [ kind>> ] map sort ;

: score-lyrics ( score -- seq )
    score-voices [ bars>> [ events>> ] map concat ] map concat
    [ marks>> [ kind>> "lyric" = ] filter
      [ value>> { [ verse>> ] [ text>> ] [ syllabic>> ]
                  [ extend>> ] } cleave 4array ] map ]
    map concat [ first3 3array ] sort-by ;

! --- MIDI readback: 384 -> 960 ticks, each fermata note
! doubled and later onsets shifted by the fermata
! durations before them ---

! { onset dur } in source ticks, the eight phrase ends.
: fermata-specs ( -- specs )
    { { 2688 384 } { 4992 1152 } { 8832 384 }
      { 11136 1152 } { 14976 384 } { 17280 1152 }
      { 21120 384 } { 23424 1152 } } ;

:: fermata-shift ( start -- ticks )
    fermata-specs [ first start < ] filter
    [ second ] map sum ;

:: at-fermata? ( start -- ? )
    fermata-specs [ first start = ] any? ;

:: fermata-midi-event ( event -- event' )
    event first3 :> dur :> midi :> start
    start start fermata-shift + 5 * 2 / midi
    start at-fermata? [ dur 2 * ] [ dur ] if 5 * 2 / 3array ;

:: midi-expected ( -- events )
    soprano-bars expected-events
    alto-bars expected-events append
    tenor-bars expected-events append
    bass-bars expected-events append
    [ fermata-midi-event ] map ;


! --- fermata-chord ratio analysis: the vertical
! sonority at each phrase end, ratios normalized to the
! lowest sounding pitch ---

:: chord-at ( sounding beat -- ratios )
    sounding [ first beat <= ] filter
    [ dup first swap third + beat > ] filter
    [ second ] map sort
    dup first [ / ] curry map ;

:: chord-analysis ( -- )
    piece >sounding :> sounding
    "fermata chords (ratios to lowest pitch):" print
    fermata-specs [ first 384 / ] map
    [| beat |
        "  beat " write beat number>string write ": " write
        sounding beat chord-at .
    ] each ;

! --- round-trips ---

:: musicxml-check ( -- )
    piece :> orig
    orig >musicxml musicxml>notation-score :> back
    "MusicXML sounding"
    orig >sounding back >sounding = verdict
    "MusicXML spelling"
    orig score-spelling back score-spelling = verdict
    "MusicXML marks"
    orig score-mark-kinds back score-mark-kinds = verdict
    "MusicXML lyrics"
    orig score-lyrics back score-lyrics = verdict ;

:: run-emitted ( string -- score )
    string ( -- ) eval
    "score" "emitted-score" lookup-word execute( -- score ) ;

:: emit-check ( -- )
    piece :> orig
    orig score>factor-program :> program
    program "bach-chorale-emitted.factor" utf8
    set-file-contents
    program run-emitted :> rebuilt
    "emit program: " write program length number>string write
    " bytes, " write
    program split-lines length number>string write
    " lines -> bach-chorale-emitted.factor" print
    "emit sounding"
    orig >sounding rebuilt >sounding = verdict
    "emit lilypond"
    orig >lilypond rebuilt >lilypond = verdict
    "emit re-emission identical"
    rebuilt score>factor-program program = verdict
    orig score>factor-program/factored :> factored
    "factored program: " write
    factored length number>string write " bytes, " write
    factored split-lines length number>string write
    " lines" print
    "factored sounding"
    orig >sounding factored run-emitted >sounding =
    verdict ;

:: validate-check ( -- )
    piece validate-score :> issues
    "validate errors: " write
    issues [ severity>> "error" = ] count
    number>string write ", warnings: " write
    issues [ severity>> "warning" = ] count
    number>string print ;

:: main ( -- )
    piece >lilypond print
    "S" soprano-voice voice-events soprano-bars
    expected-events compare
    "A" alto-voice voice-events alto-bars
    expected-events compare
    "T" tenor-voice voice-events tenor-bars
    expected-events compare
    "B" bass-voice voice-events bass-bars
    expected-events compare
    validate-check
    chord-analysis
    piece "bach-chorale-ji.mid" write-midi-file
    "wrote bach-chorale-ji.mid" print
    "MIDI readback"
    "bach-chorale-ji.mid" file>voices concat
    midi-expected compare
    musicxml-check
    emit-check ;
MAIN: main
