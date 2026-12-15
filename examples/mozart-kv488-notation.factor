! Mozart Piano Concerto No. 23 in A major, KV 488,
! I. Allegro, bars 1-18: the fifth real-piece validation
! of music.notation, after the Turkish March, the
! Invention No. 1, the BWV 244 chorale and the Dvorak
! quartet, and the first orchestral excerpt -- eight
! parts in nested wind and string bracket-groups, two
! transposing parts (clarinets and horns in A, written in
! C major against the A-major score), eight-bar rests
! before the winds enter, and part extraction with cues
! and multi-measure rests from the real score. The piano
! is tacet for the whole excerpt (it enters at bar 67)
! and is omitted.
!
! Source: Mutopia Project edition (maintainer Willow
! Chargin, CC0-1.0, Mutopia-2019/01/21-2229), from
! Wolfgang Amadeus Mozart's Werke, Breitkopf and Haertel
! 1879; composition public domain.
!   https://github.com/MutopiaProject/MutopiaProject
!   ftp/MozartWA/KV488/Mozart-KV488/Mozart-KV488-lys/
!     01_allegro/{flute,clarinet,bassoon,horn,violin-i,
!     violin-ii,viola,cello}.ily
! The voices below are authored in the notation DSL from
! those .ily voice bodies (relative octaves resolved,
! spelling as printed; the clarinet and horn voices are
! written pitch in C major under a C tonic, everything
! else concert A major under an A tonic). Every concert
! pitch and onset was checked against a MIDI rendering
! of the eight Mutopia voices (LilyPond applies the
! declared \transposition to MIDI, so the rendering is
! concert pitch): the expected-event tables below are
! that rendering in { onset-beats midi beats } form, ties
! merged. Two exceptions are written out in the bassoon
! table: the unison bars 12 and 18 sound once in the
! rendering but are two players, so those events appear
! twice, and staccato notes (which the rendering halves)
! carry their written durations. This is a check against
! the edition's data, not against the 1879 scan.
!
! Tuning: A major tonic anchor A4 = 5/3, triadic table.
! The written C-major clarinet and horn lines resolve
! under a C tonic and the A transposition (ratio 5/6)
! lands them on the same ratios as the strings: written
! g5 (ratio 3) sounds e5 (5/2), as the violins' e5.
!
! Run from the repo root:
!   factor -roots=$PWD examples/mozart-kv488-notation.factor
! Prints the LilyPond score and the MATCH verdicts:
! per-part concert sounding against the tables,
! validation clean, MusicXML and emit round-trips, part
! names, the clarinet part with Violin I cues (printed at
! written pitch) and the horn part's multi-measure rest.
! Also writes the full-score, clarinet-cues and horn-part
! LilyPond sources and the just-intonation MIDI to
! ~/workspace/your_files/.
USING: accessors arrays combinators eval formatting io
       io.encodings.utf8 io.files kernel locals make math
       math.functions math.parser music.notation
       music.notation.emit music.notation.from-musicxml
       music.notation.lilypond music.notation.midi
       music.notation.model music.notation.musicxml
       music.notation.parts music.notation.pitches
       music.notation.sounding music.notation.tuning prettyprint
       sequences sets sorting vocabs words ;
IN: mozart-kv488.notation

! --- winds (bars 1-8 rest, entry at bar 9) ---

: flute-voice ( -- voice )
    a4 [ [ r w , barline , r w , barline , r w , barline ,
      r w , barline , r w , barline , r w , barline ,
      r w , barline , r w , barline ,
      e6 h piano slur-start , cis6 h slur-end , barline ,
      d6 q. slur-start , fis6 e slur-end , b5 e slur-start ,
      d6 e slur-end , gis5 e slur-start , b5 e slur-end ,
      barline ,
      a5 q slur-start , gis5 q , fis5 q , e5 q slur-end ,
      barline ,
      e5 q. slur-start , gis5 s , fis5 s , e5 q slur-end ,
      r q , barline ,
      r w , barline ,
      r q , d6 q staccato , f5 q slur-start ,
      e5 q slur-end , barline ,
      cis6 q. slur-start , d6 e slur-end ,
      b5 q. slur-start , cis6 e slur-end , barline ,
      a5 e , e5 e , a5 e , cis6 e , e6 e , e6 e , e6 e ,
      e6 e , barline ,
      cis6 q. slur-start , d6 e slur-end ,
      b5 q. slur-start , cis6 e slur-end , barline ,
      a5 h forte , r e , a5 e , a5 e , a5 e ,
    ] voice ] with-tonic ;

! Clarinet I, written in C major.
: clarinet1-voice ( -- voice )
    c4 [ [ c4 "major" key-change ,
      r w , barline , r w , barline , r w , barline ,
      r w , barline , r w , barline , r w , barline ,
      r w , barline , r w , barline ,
      g5 h piano slur-start , e5 h slur-end , barline ,
      f5 q. slur-start , a5 e slur-end , d5 e slur-start ,
      f5 e slur-end , b4 e slur-start , d5 e slur-end ,
      barline ,
      c5 q slur-start , g5 q , f5 q , e5 q slur-end ,
      barline ,
      e5 q. slur-start , g5 s , f5 s , e5 q slur-end ,
      r q , barline ,
      r q , a5 q staccato , cis5 q slur-start ,
      d5 q slur-end , barline ,
      r q , [ b4 , d5 , ] cmn-raw chord q slur-start ,
      [ c5 , ees5 , ] cmn-raw chord q ,
      [ b4 , d5 , ] cmn-raw chord q slur-end , barline ,
      [ c5 , g5 , ] cmn-raw chord q ,
      [ a5 , c6 , ] cmn-raw chord h slur-start ,
      [ g5 , b5 , ] cmn-raw chord q slur-end , barline ,
      c6 q slur-start , e5 q , g5 q , b5 q slur-end ,
      barline ,
      c6 q , [ a5 , c6 , ] cmn-raw chord h slur-start ,
      [ g5 , b5 , ] cmn-raw chord q slur-end , barline ,
      [ g5 , c6 , ] cmn-raw chord q forte ,
      [ e4 , c5 , ] cmn-raw chord h ,
      [ e4 , c5 , ] cmn-raw chord q ,
    ] voice ] with-tonic stem-up ;

! Clarinet II, written in C major.
: clarinet2-voice ( -- voice )
    c4 [ [ r w , barline , r w , barline , r w , barline ,
      r w , barline , r w , barline , r w , barline ,
      r w , barline , r w , barline ,
      g4 h piano slur-start , bes4 h slur-end , barline ,
      a4 q slur-start , c5 q , a4 q , f4 q slur-end ,
      barline ,
      g4 q , r q , r h , barline ,
      r w , barline , r w , barline , r w , barline ,
      r w , barline ,
      g5 q , g4 q , d5 h , barline ,
      e5 q , r q , r h , barline ,
      r w ,
    ] voice ] with-tonic stem-down ;

: bassoon1-voice ( -- voice )
    a4 [ [ r w , barline , r w , barline , r w , barline ,
      r w , barline , r w , barline , r w , barline ,
      r w , barline , r w , barline ,
      cis4 h piano slur-start , e4 h slur-end , barline ,
      d4 q slur-start , fis4 q , d4 q , b3 q slur-end ,
      barline ,
      cis4 q , r q , r h , barline ,
      r q , d3 q , a3 q , a2 q , barline ,
      r q , [ d4 , fis4 , ] cmn-raw chord q slur-start ,
      [ e4 , g4 , ] cmn-raw chord q ,
      [ d4 , fis4 , ] cmn-raw chord q slur-end , barline ,
      r w , barline ,
      r q , fis4 q slur-start , d4 q , e4 q slur-end ,
      barline ,
      cis4 q , a3 q , gis3 q , e3 q , barline ,
      a3 q , fis3 q , d3 q , e3 q , barline ,
      a3 e forte , a3 e , a3 e , a3 e , a3 e , a3 e ,
      g3 e , g3 e ,
    ] voice ] with-tonic stem-up ;

: bassoon2-voice ( -- voice )
    a4 [ [ r w , barline , r w , barline , r w , barline ,
      r w , barline , r w , barline , r w , barline ,
      r w , barline , r w , barline ,
      a2 q , a3 q , a3 q , a3 q , barline ,
      a3 q , a3 q , a3 q , a3 q , barline ,
      a3 q , r q , r h , barline ,
      r q , d3 q , a3 q , a2 q , barline ,
      r w , barline , r w , barline , r w , barline ,
      r q , a2 q , gis2 q , e2 q , barline ,
      a2 q , fis2 q , d2 q , e2 q , barline ,
      a2 e forte , a3 e , a3 e , a3 e , a3 e , a3 e ,
      g3 e , g3 e ,
    ] voice ] with-tonic stem-down ;

! Horns in A, written in C major; the two horns share
! one voice of two-note chords except bar 17.
: horn1-voice ( -- voice )
    c4 [ [ c4 "major" key-change ,
      r w , barline , r w , barline , r w , barline ,
      r w , barline , r w , barline , r w , barline ,
      r w , barline , r w , barline ,
      [ c4 , c5 , ] cmn-raw chord w piano tie , barline ,
      [ c4 , c5 , ] cmn-raw chord w tie , barline ,
      [ c4 , c5 , ] cmn-raw chord q , r q , r q ,
      [ c4 , c5 , ] cmn-raw chord q , barline ,
      [ c4 , c5 , ] cmn-raw chord h. , r q , barline ,
      r w , barline , r w , barline , r w , barline ,
      [ c4 , c5 , ] cmn-raw chord e ,
      [ g3 , g4 , ] cmn-raw chord e ,
      [ c4 , c5 , ] cmn-raw chord e ,
      [ e4 , e5 , ] cmn-raw chord e ,
      [ g4 , g5 , ] cmn-raw chord q ,
      [ g4 , g5 , ] cmn-raw chord q , barline ,
      e5 q. , f5 e , d5 q. , e5 e , barline ,
      [ e4 , c5 , ] cmn-raw chord q forte ,
      [ c4 , c5 , ] cmn-raw chord e. ,
      [ c4 , c5 , ] cmn-raw chord s ,
      [ c4 , c5 , ] cmn-raw chord q ,
      [ c4 , c5 , ] cmn-raw chord q ,
    ] voice ] with-tonic stem-up ;

: horn2-voice ( -- voice )
    c4 [ [ r w , barline , r w , barline , r w , barline ,
      r w , barline , r w , barline , r w , barline ,
      r w , barline , r w , barline ,
      r w , barline , r w , barline , r w , barline ,
      r w , barline , r w , barline , r w , barline ,
      r w , barline , r w , barline ,
      c5 h. , g4 q , barline ,
      r w ,
    ] voice ] with-tonic stem-down ;

! --- strings ---

: violin1-voice ( -- voice )
    a4 [ [ e5 h piano slur-start , cis5 h slur-end ,
      barline ,
      d5 q. slur-start , fis5 e slur-end , b4 e slur-start ,
      d5 e slur-end , gis4 e slur-start , b4 e slur-end ,
      barline ,
      a4 q slur-start , gis4 q , fis4 q , e4 q slur-end ,
      barline ,
      e4 q. slur-start , gis4 s , fis4 s , e4 q slur-end ,
      r q , barline ,
      a3 h tie , a3 e , gis3 e slur-start , d4 e slur-end ,
      d4 e staccato , barline ,
      cis4 h tie , cis4 e , b3 e slur-start ,
      fis4 e slur-end , fis4 e staccato , barline ,
      e4 e staccato , e4 e staccato , fis4 e staccato ,
      gis4 e staccato , a4 e staccato , b4 e staccato ,
      cis5 e staccato , d5 e staccato , barline ,
      e5 e slur-start , dis5 e , d5 e , cis5 e ,
      b4 q slur-end , r q , barline ,
      r w , barline , r w , barline , r w , barline ,
      r w , barline ,
      [ d4 , b4 , fis5 , ] cmn-raw chord q forte , r q ,
      r h , barline ,
      [ d4 , b4 , gis5 , ] cmn-raw chord q forte , r q ,
      r h , barline ,
      r w , barline , r w , barline , r w , barline ,
      [ a4 , a5 , ] cmn-raw chord h forte , r e ,
      a4 e , a4 e , a4 e ,
    ] voice ] with-tonic ;

: violin2-voice ( -- voice )
    a4 [ [ e4 h piano slur-start , g4 h slur-end , barline ,
      fis4 q slur-start , a4 q , fis4 q , d4 q slur-end ,
      barline ,
      cis4 q slur-start , e4 q , d4 q , cis4 q slur-end ,
      barline ,
      cis4 q. slur-start , e4 s , d4 s , cis4 q slur-end ,
      r q , barline ,
      r w , barline ,
      a3 h tie , a3 e , gis3 e slur-start , d4 e slur-end ,
      d4 e staccato , barline ,
      cis4 e staccato , cis4 e staccato , d4 e staccato ,
      e4 e staccato , fis4 e staccato , gis4 e staccato ,
      a4 e staccato , b4 e staccato , barline ,
      cis5 e slur-start , c5 e , b4 e , a4 e ,
      gis4 q slur-end , r q , barline ,
      r w , barline , r w , barline , r w , barline ,
      r w , barline ,
      [ d4 , b4 , fis5 , ] cmn-raw chord q forte , r q ,
      r h , barline ,
      [ d4 , b4 , gis5 , ] cmn-raw chord q forte , r q ,
      r h , barline ,
      r w , barline , r w , barline , r w , barline ,
      [ a4 , a5 , ] cmn-raw chord h forte , r e ,
      a4 e , a4 e , a4 e ,
    ] voice ] with-tonic ;

: viola-voice ( -- voice )
    a4 [ [ cis4 h piano slur-start , e4 h slur-end ,
      barline ,
      d4 q slur-start , fis4 q , d4 q , b3 q slur-end ,
      barline ,
      e3 q , r q , r q , a3 q , barline ,
      a3 h. , r q , barline ,
      r q , e3 q slur-start , d3 q , gis3 q slur-end ,
      barline ,
      r q , a3 q slur-start , fis3 q , b3 q slur-end ,
      barline ,
      cis4 q , r q , r h , barline ,
      r w , barline , r w , barline , r w , barline ,
      r w , barline , r w , barline ,
      d4 q forte , r q , r h , barline ,
      e4 q forte , r q , r h , barline ,
      r w , barline , r w , barline , r w , barline ,
      [ cis4 , e4 , ] cmn-raw chord e forte ,
      [ cis4 , e4 , ] cmn-raw chord e ,
      [ cis4 , e4 , ] cmn-raw chord e ,
      [ cis4 , e4 , ] cmn-raw chord e ,
      [ cis4 , e4 , ] cmn-raw chord e ,
      [ cis4 , e4 , ] cmn-raw chord e ,
      [ cis4 , e4 , ] cmn-raw chord e ,
      [ cis4 , e4 , ] cmn-raw chord e ,
    ] voice ] with-tonic ;

: cello-voice ( -- voice )
    a4 [ [ a3 q piano , a3 q , a3 q , a3 q , barline ,
      a3 q , a3 q , a3 q , a3 q , barline ,
      a3 q , r q , r h , barline ,
      r q , d3 q , a3 q , a2 q , barline ,
      r q , cis4 q slur-start , b3 q , e3 q slur-end ,
      barline ,
      r q , fis3 q slur-start , d3 q , gis2 q slur-end ,
      barline ,
      a2 q , r q , r h , barline ,
      e4 h tie , e4 e slur-start , dis4 e , d4 e ,
      b3 e slur-end , barline ,
      a3 q , r q , r h , barline ,
      r w , barline , r w , barline , r w , barline ,
      d3 q forte , r q , r h , barline ,
      e3 q forte , r q , r h , barline ,
      r w , barline , r w , barline , r w , barline ,
      a3 e forte , a3 e , a3 e , a3 e , a3 e , a3 e ,
      g3 e , g3 e ,
    ] voice ] with-tonic ;

: piece ( -- score )
    flute-voice 1array treble-staff "Flute" named
    clarinet1-voice clarinet2-voice 2array treble-staff
    a-transposition transposing "Clarinets in A" named
    bassoon1-voice bassoon2-voice 2array bass-staff
    "Bassoons" named
    horn1-voice horn2-voice 2array treble-staff
    a-transposition transposing "Horns in A" named
    4array bracket-group "Winds" named
    violin1-voice 1array treble-staff "Violin I" named
    violin2-voice 1array treble-staff "Violin II" named
    viola-voice 1array "alto" swap make-staff "Viola" named
    cello-voice 1array bass-staff "Violoncello" named
    4array bracket-group "Strings" named
    2array bracket-group "Orchestra" named
    1array <score>
    a4 >>tonic "major" >>mode { 4 4 } >>time
    "Piano Concerto No. 23, KV 488, I (bars 1-18)"
    score-title
    "Wolfgang Amadeus Mozart" score-composer
    "KV 488" score-opus
    "indent = 32\\mm" score-paper ;

! --- expected concert events: { onset-beats midi beats },
! ties merged, from the Mutopia MIDI rendering ---

: flute-expected ( -- events )
    {
      { 32 88 2 } { 34 85 2 } { 36 86 3/2 } { 75/2 90 1/2 }
      { 38 83 1/2 } { 77/2 86 1/2 } { 39 80 1/2 } { 79/2 83 1/2 }
      { 40 81 1 } { 41 80 1 } { 42 78 1 } { 43 76 1 }
      { 44 76 3/2 } { 91/2 80 1/4 } { 183/4 78 1/4 } { 46 76 1 }
      { 53 86 1 } { 54 77 1 } { 55 76 1 } { 56 85 3/2 }
      { 115/2 86 1/2 } { 58 83 3/2 } { 119/2 85 1/2 } { 60 81 1/2 }
      { 121/2 76 1/2 } { 61 81 1/2 } { 123/2 85 1/2 } { 62 88 1/2 }
      { 125/2 88 1/2 } { 63 88 1/2 } { 127/2 88 1/2 } { 64 85 3/2 }
      { 131/2 86 1/2 } { 66 83 3/2 } { 135/2 85 1/2 } { 68 81 2 }
      { 141/2 81 1/2 } { 71 81 1/2 } { 143/2 81 1/2 }
    } ;

: clarinet-expected ( -- events )
    {
      { 32 64 2 } { 32 76 2 } { 34 67 2 } { 34 73 2 }
      { 36 66 1 } { 36 74 3/2 } { 37 69 1 } { 75/2 78 1/2 }
      { 38 66 1 } { 38 71 1/2 } { 77/2 74 1/2 } { 39 62 1 }
      { 39 68 1/2 } { 79/2 71 1/2 } { 40 64 1 } { 40 69 1 }
      { 41 76 1 } { 42 74 1 } { 43 73 1 } { 44 73 3/2 }
      { 91/2 76 1/4 } { 183/4 74 1/4 } { 46 73 1 } { 49 78 1 }
      { 50 70 1 } { 51 71 1 } { 53 68 1 } { 53 71 1 }
      { 54 69 1 } { 54 72 1 } { 55 68 1 } { 55 71 1 }
      { 56 69 1 } { 56 76 1 } { 57 78 2 } { 57 81 2 }
      { 59 76 1 } { 59 80 1 } { 60 76 1 } { 60 81 1 }
      { 61 64 1 } { 61 73 1 } { 62 71 2 } { 62 76 1 }
      { 63 80 1 } { 64 73 1 } { 64 81 1 } { 65 78 2 }
      { 65 81 2 } { 67 76 1 } { 67 80 1 } { 68 76 1 }
      { 68 81 1 } { 69 61 2 } { 69 69 2 } { 71 61 1 }
      { 71 69 1 }
    } ;

: bassoon-expected ( -- events )
    {
      { 32 45 1 } { 32 61 2 } { 33 57 1 } { 34 57 1 }
      { 34 64 2 } { 35 57 1 } { 36 57 1 } { 36 62 1 }
      { 37 57 1 } { 37 66 1 } { 38 57 1 } { 38 62 1 }
      { 39 57 1 } { 39 59 1 } { 40 57 1 } { 40 61 1 }
      { 45 50 1 } { 45 50 1 } { 46 57 1 } { 46 57 1 }
      { 47 45 1 } { 47 45 1 } { 49 62 1 } { 49 66 1 }
      { 50 64 1 } { 50 67 1 } { 51 62 1 } { 51 66 1 }
      { 57 66 1 } { 58 62 1 } { 59 64 1 } { 60 61 1 }
      { 61 45 1 } { 61 57 1 } { 62 44 1 } { 62 56 1 }
      { 63 40 1 } { 63 52 1 } { 64 45 1 } { 64 57 1 }
      { 65 42 1 } { 65 54 1 } { 66 38 1 } { 66 50 1 }
      { 67 40 1 } { 67 52 1 } { 68 45 1/2 } { 68 57 1/2 }
      { 137/2 57 1/2 } { 137/2 57 1/2 } { 69 57 1/2 } { 69 57 1/2 }
      { 139/2 57 1/2 } { 139/2 57 1/2 } { 70 57 1/2 } { 70 57 1/2 }
      { 141/2 57 1/2 } { 141/2 57 1/2 } { 71 55 1/2 } { 71 55 1/2 }
      { 143/2 55 1/2 } { 143/2 55 1/2 }
    } ;

: horn-expected ( -- events )
    {
      { 32 57 9 } { 32 69 9 } { 43 57 1 } { 43 69 1 }
      { 44 57 3 } { 44 69 3 } { 60 57 1/2 } { 60 69 1/2 }
      { 121/2 52 1/2 } { 121/2 64 1/2 } { 61 57 1/2 } { 61 69 1/2 }
      { 123/2 61 1/2 } { 123/2 73 1/2 } { 62 64 1 } { 62 76 1 }
      { 63 64 1 } { 63 76 1 } { 64 69 3 } { 64 73 3/2 }
      { 131/2 74 1/2 } { 66 71 3/2 } { 67 64 1 } { 135/2 73 1/2 }
      { 68 61 1 } { 68 69 1 } { 69 57 3/4 } { 69 69 3/4 }
      { 279/4 57 1/4 } { 279/4 69 1/4 } { 70 57 1 } { 70 69 1 }
      { 71 57 1 } { 71 69 1 }
    } ;

: violin1-expected ( -- events )
    {
      { 0 76 2 } { 2 73 2 } { 4 74 3/2 } { 11/2 78 1/2 }
      { 6 71 1/2 } { 13/2 74 1/2 } { 7 68 1/2 } { 15/2 71 1/2 }
      { 8 69 1 } { 9 68 1 } { 10 66 1 } { 11 64 1 }
      { 12 64 3/2 } { 27/2 68 1/4 } { 55/4 66 1/4 } { 14 64 1 }
      { 16 57 5/2 } { 37/2 56 1/2 } { 19 62 1/2 } { 39/2 62 1/2 }
      { 20 61 5/2 } { 45/2 59 1/2 } { 23 66 1/2 } { 47/2 66 1/2 }
      { 24 64 1/2 } { 49/2 64 1/2 } { 25 66 1/2 } { 51/2 68 1/2 }
      { 26 69 1/2 } { 53/2 71 1/2 } { 27 73 1/2 } { 55/2 74 1/2 }
      { 28 76 1/2 } { 57/2 75 1/2 } { 29 74 1/2 } { 59/2 73 1/2 }
      { 30 71 1 } { 48 62 1 } { 48 71 1 } { 48 78 1 }
      { 52 62 1 } { 52 71 1 } { 52 80 1 } { 68 69 2 }
      { 68 81 2 } { 141/2 69 1/2 } { 71 69 1/2 } { 143/2 69 1/2 }
    } ;

: violin2-expected ( -- events )
    {
      { 0 64 2 } { 2 67 2 } { 4 66 1 } { 5 69 1 }
      { 6 66 1 } { 7 62 1 } { 8 61 1 } { 9 64 1 }
      { 10 62 1 } { 11 61 1 } { 12 61 3/2 } { 27/2 64 1/4 }
      { 55/4 62 1/4 } { 14 61 1 } { 20 57 5/2 } { 45/2 56 1/2 }
      { 23 62 1/2 } { 47/2 62 1/2 } { 24 61 1/2 } { 49/2 61 1/2 }
      { 25 62 1/2 } { 51/2 64 1/2 } { 26 66 1/2 } { 53/2 68 1/2 }
      { 27 69 1/2 } { 55/2 71 1/2 } { 28 73 1/2 } { 57/2 72 1/2 }
      { 29 71 1/2 } { 59/2 69 1/2 } { 30 68 1 } { 48 62 1 }
      { 48 71 1 } { 48 78 1 } { 52 62 1 } { 52 71 1 }
      { 52 80 1 } { 68 69 2 } { 68 81 2 } { 141/2 69 1/2 }
      { 71 69 1/2 } { 143/2 69 1/2 }
    } ;

: viola-expected ( -- events )
    {
      { 0 61 2 } { 2 64 2 } { 4 62 1 } { 5 66 1 }
      { 6 62 1 } { 7 59 1 } { 8 52 1 } { 11 57 1 }
      { 12 57 3 } { 17 52 1 } { 18 50 1 } { 19 56 1 }
      { 21 57 1 } { 22 54 1 } { 23 59 1 } { 24 61 1 }
      { 48 62 1 } { 52 64 1 } { 68 61 1/2 } { 68 64 1/2 }
      { 137/2 61 1/2 } { 137/2 64 1/2 } { 69 61 1/2 } { 69 64 1/2 }
      { 139/2 61 1/2 } { 139/2 64 1/2 } { 70 61 1/2 } { 70 64 1/2 }
      { 141/2 61 1/2 } { 141/2 64 1/2 } { 71 61 1/2 } { 71 64 1/2 }
      { 143/2 61 1/2 } { 143/2 64 1/2 }
    } ;

: cello-expected ( -- events )
    {
      { 0 57 1 } { 1 57 1 } { 2 57 1 } { 3 57 1 }
      { 4 57 1 } { 5 57 1 } { 6 57 1 } { 7 57 1 }
      { 8 57 1 } { 13 50 1 } { 14 57 1 } { 15 45 1 }
      { 17 61 1 } { 18 59 1 } { 19 52 1 } { 21 54 1 }
      { 22 50 1 } { 23 44 1 } { 24 45 1 } { 28 64 5/2 }
      { 61/2 63 1/2 } { 31 62 1/2 } { 63/2 59 1/2 } { 32 57 1 }
      { 48 50 1 } { 52 52 1 } { 68 57 1/2 } { 137/2 57 1/2 }
      { 69 57 1/2 } { 139/2 57 1/2 } { 70 57 1/2 } { 141/2 57 1/2 }
      { 71 55 1/2 } { 143/2 55 1/2 }
    } ;

! --- checks ---

! Sounding ratio to nearest MIDI number; A4 sounds at
! ratio 5/3 under the A anchor, so 69 anchors there.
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

! Mark kinds with ties counted once per event, as in the
! quartet example.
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

:: write-ly ( score name -- )
    score >lilypond "\\version \"2.24.4\"\n" swap append
    "~/workspace/your_files/mozart-kv488-" name append
    ".ly" append
    dup "wrote " write print
    utf8 set-file-contents ;

:: main ( -- )
    piece >lilypond print nl
    0 "Flute" flute-expected part-check
    1 "Clarinets in A" clarinet-expected part-check
    2 "Bassoons" bassoon-expected part-check
    3 "Horns in A" horn-expected part-check
    4 "Violin I" violin1-expected part-check
    5 "Violin II" violin2-expected part-check
    6 "Viola" viola-expected part-check
    7 "Violoncello" cello-expected part-check
    "validation" piece validate-score empty? verdict
    piece :> orig
    orig >musicxml musicxml>notation-score :> back
    "MusicXML sounding"
    orig >sounding back >sounding = verdict
    "MusicXML spelling"
    orig score-spelling back score-spelling = verdict
    "MusicXML marks"
    orig score-mark-kinds back score-mark-kinds = verdict
    "MusicXML grouping"
    back staves>> first dup ensemble-group?
    swap staves>> [ ensemble-group? ] all? and verdict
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
    { "Flute" "Clarinets in A" "Bassoons" "Horns in A"
      "Violin I" "Violin II" "Viola" "Violoncello" } =
    verdict
    orig 1 4 extract-part-with-cues :> clarinet-cues
    "clarinet cues at written pitch, labeled"
    clarinet-cues >lilypond
    [ "\\tweak font-size #-3 g''2" swap subseq? ]
    [ "\"Violin I\"" swap subseq? ] bi and verdict
    "clarinet cues do not sound"
    clarinet-cues sounding-midi by-onset-midi
    clarinet-expected by-onset-midi = verdict
    orig 3 extract-part :> horn-part
    "horn part multi-measure rest"
    horn-part >lilypond "R1*8" swap subseq? verdict
    orig "score" write-ly
    clarinet-cues "clarinet-cues" write-ly
    horn-part "horn-part" write-ly
    orig "~/workspace/your_files/mozart-kv488-ji.mid"
    write-midi-file
    "wrote ~/workspace/your_files/mozart-kv488-ji.mid" print ;

MAIN: main
