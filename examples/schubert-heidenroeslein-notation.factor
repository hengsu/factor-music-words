! Schubert "Heidenroeslein" D. 257 (Op. 3, No. 3), the
! complete song: the sixth real-piece validation of
! music.notation, after the Turkish March, the Invention
! No. 1, the BWV 244 chorale, the Dvorak quartet and the
! Mozart KV 488 excerpt, and the first solo song -- voice
! and piano, a 16-bar strophic strain in G major, 2/4,
! repeated three times for Goethe's three verses. Each
! verse has 46 syllables over the voice's 60 notes: 14
! untied melisma notes, seven to nine of them carrying
! the extender line in each verse. The piano is the
! alternating bass and offbeat chords of the original,
! with a two-bar postlude (appoggiaturas, staccato,
! second voices in both staves) before each repeat.
!
! Source: Mutopia Project edition by Ph. Raynaud
! (Mutopia-2008/09/28-1555), from Breitkopf & Haertel
! (1884-1897); composition, poem and typesetting are
! public domain.
!   https://www.mutopiaproject.org/ftp/SchubertF/D257/
!     SchubertF-D257-Heidenroeslein/
!     SchubertF-D257-Heidenroeslein.ly
! The voices below are authored in the notation DSL from
! that .ly file's voice bodies (relative octaves
! resolved, spelling as printed). Every pitch, onset and
! written duration was checked note for note against a
! MIDI rendering of the three Mutopia voices (the source
! file itself no longer compiles under LilyPond 2.24, so
! the voice bodies were rendered in a minimal harness;
! this is a check against the edition's data, not
! against the Breitkopf scan): voice 60, piano right
! hand 88, left hand 44 sounding events per strain,
! 192 a strain and 576 over the three verses (the four
! appoggiaturas a strain are grace notes and do not
! sound in the projection; 196 written note events a
! strain counting them). The expected-event tables below are that
! rendering in { onset-beats midi beats } form, with
! three accountings written out: staccato notes (which
! the rendering halves) carry their written durations,
! the appoggiaturas are dropped, and the two right-hand
! unisons in bar 16 (upper and lower voice both on g4,
! eighth and quarter), which the rendering merges, are
! listed twice.
!
! Lyric alignment is the one place the source data does
! not survive its own engraving: rendered with a modern
! LilyPond, the Mutopia lyric lines drift against the
! melody (the refrain text ends at bar 10), because the
! extender tokens interact with beam melismas. The
! syllable-to-note alignment here is therefore taken
! from the OpenScore Lieder corpus transcription of the
! same song (CC0, MusicXML; the Mutopia text and
! extender placement agree with it verse by verse), and
! the lyric-line "_" slots spell the melismas out so
! the model alignment is exact by construction.
!
! Tuning: G major tonic, triadic table anchored at
! G4 = 3/2, so A4 = 5/3 and the MIDI anchor is A4 = 440
! exactly. The tonic chord is exact (G B D =
! 1 : 5/4 : 3/2); the dominant chord D F# A carries the
! table's comma placement (A a syntonic comma flat of
! the exact fifth above D), the usual triadic trade.
!
! Marks as printed: fermatas at bars 10 and 12 (voice,
! right-hand chord, and in the left hand a fermata rest
! in bar 10 and the bass note in bar 12), piano pp,
! cresc. at bar 9, pp again at the refrain, sforzatos in
! the postlude, "nachgebend" and "wie oben" over the
! voice, Lieblich with metronome 69. Added where
! musical, and not in the source: phrase slurs over the
! three vocal phrases and breath marks after bars 4 and
! 14, where the following rests absorb the breath gap
! in the performance layer. The postlude slurs are
! simplified to phrase pairs; the source's double-slur
! engraving there is not reproduced exactly.
!
! Run from the repo root:
!   factor -roots=$PWD \
!     examples/schubert-heidenroeslein-notation.factor
! Prints the LilyPond score and the MATCH verdicts:
! per-part sounding against the tables over all three
! verses, validation clean, MusicXML and emit
! round-trips including the three lyric verses, part
! extraction, and the just-intonation MIDI readback with
! the fermata stretches and staccato shortening
! accounted. Also writes the LilyPond source, MusicXML
! and MIDI to ~/workspace/your_files/.
USING: accessors arrays combinators eval io
       io.encodings.utf8 io.files kernel locals make math
       math.functions math.parser music.midi
       music.notation music.notation.abc
       music.notation.emit music.notation.from-musicxml
       music.notation.lilypond music.notation.midi
       music.notation.model music.notation.musicxml
       music.notation.parts music.notation.pitches
       music.notation.sounding music.notation.tuning
       prettyprint sequences sets sorting vocabs words ;
IN: schubert-heidenroeslein.notation

! --- the verses: 46 syllables and 14 melisma slots
! each, "_" consuming a note without a syllable, a
! trailing "_" on a syllable carrying the extender ---

: verse-one ( -- syllables )
    {
      "Sah" "ein" "Knab’" "ein" "Rös-" "_" "-lein_" "_"
      "stehn," "Rös-" "-lein" "auf" "der" "Hei-" "-den,"
      "War" "so" "jung" "und" "mor-" "_" "-gen-" "_"
      "-schön," "Lief" "er" "schnell," "es" "nah_" "_"
      "zu_" "_" "sehn," "Sah’s_" "_" "mit_" "_" "vie-"
      "_" "-len_" "_" "Freu-" "_" "-den." "Rös-"
      "-lein," "Rös-" "-lein," "Rös-" "-lein_" "_" "rot,"
      "Rös-" "-lein" "auf" "der" "Hei-" "_" "_" "-den."
    } ;

: verse-two ( -- syllables )
    {
      "Kna-" "-be" "sprach:" "Ich" "bre-" "_" "-che_" "_"
      "dich," "Rös-" "-lein" "auf" "der" "Hei-" "-den!"
      "Rös-" "-lein" "sprach:" "Ich" "ste-" "_" "-che_"
      "_" "dich," "Dass" "du" "e-" "-wig" "denkst_" "_"
      "an_" "_" "mich," "Und_" "_" "ich_" "_" "will’s_"
      "_" "nicht_" "_" "lei-" "_" "-den." "Rös-"
      "-lein," "Rös-" "-lein," "Rös-" "-lein_" "_" "rot,"
      "Rös-" "-lein" "auf" "der" "Hei-" "_" "_" "-den."
    } ;

: verse-three ( -- syllables )
    {
      "Und" "der" "wil-" "-de" "Kna-" "_" "-be_" "_"
      "brach" "’sRös-" "-lein" "auf" "der" "Hei-" "-den;"
      "Rös-" "-lein" "wehr-" "-te" "sich_" "_" "und_" "_"
      "stach," "Half" "ihm" "doch" "kein" "Weh_" "_"
      "und_" "_" "Ach," "Musst_" "_" "es_" "_" "e-" "_"
      "-ben_" "_" "lei-" "_" "-den." "Rös-" "-lein,"
      "Rös-" "-lein," "Rös-" "-lein_" "_" "rot," "Rös-"
      "-lein" "auf" "der" "Hei-" "_" "_" "-den."
    } ;

! --- the voices, authored under a G tonic; each voice
! is the 16-bar strain under a threefold plain repeat ---

: vocal-voice ( -- voice )
    g4 [ [ [ b4 e phrase-slur-start 1/4 69 metronome
             "Lieblich." text-above , b4 , b4 , b4 ,
             barline ,
             d5 s beam-start , c5 beam-end ,
             c5 beam-start , b4 beam-end , a4 q , barline ,
             a4 e , a4 , b4 , c5 forced-accidental ,
             barline ,
             d5 q , g5 e phrase-slur-end breath , r e ,
             barline ,
             b4 e phrase-slur-start , b4 , b4 , b4 ,
             barline ,
             d5 s beam-start , cis5 beam-end ,
             cis5 beam-start , b4 beam-end , a4 q ,
             barline ,
             d5 e , d5 , e5 e. , d5 s , barline ,
             cis5 s beam-start , d5 beam-end ,
             e5 beam-start , fis5 beam-end , d5 q ,
             barline ,
             d5 s beam-start , fis5 beam-end ,
             e5 beam-start , d5 beam-end ,
             cis5 beam-start , b4 beam-end ,
             ais4 beam-start , b4 beam-end , barline ,
             g5 e. beam-start , cis5 s beam-end ,
             d5 q fermata phrase-slur-end , barline ,
             a4 e phrase-slur-start "nachgebend" text-above ,
             a4 , b4 , c5 forced-accidental , barline ,
             d5 e , e5 s beam-start , fis5 beam-end ,
             g5 q fermata , barline ,
             e5 e "wie oben" text-above , g5 , c5 , e5 ,
             barline ,
             g4 e , b4 s beam-start , a4 beam-end ,
             g4 q phrase-slur-end breath , barline ,
             r h , barline ,
             r h , barline ,
           ] 3 repeat-times , ] voice ] with-tonic
    verse-one lyric-line
    2 verse-two lyric-line-verse
    3 verse-three lyric-line-verse ;

: piano-rh-voice ( -- voice )
    g4 [ [ [ r e , [ d4 , g4 , b4 , ] cmn-raw chord e pp ,
             r , [ d4 , g4 , b4 , ] cmn-raw chord ,
             barline ,
             r e , [ e4 , a4 , c5 , ] cmn-raw chord e ,
             r , [ e4 , a4 , c5 , ] cmn-raw chord ,
             barline ,
             r e , [ d4 , a4 , c5 , ] cmn-raw chord e ,
             r , [ d4 , fis4 , a4 , ] cmn-raw chord ,
             barline ,
             r e , [ d4 , g4 , d5 , ] cmn-raw chord e ,
             r , [ d4 , g4 , b4 , ] cmn-raw chord ,
             barline ,
             r e , [ d4 , g4 , b4 , ] cmn-raw chord e ,
             r , [ d4 , g4 , b4 , ] cmn-raw chord ,
             barline ,
             r e , [ e4 , a4 , cis5 , ] cmn-raw chord e ,
             r , [ e4 , a4 , cis5 , ] cmn-raw chord ,
             barline ,
             r e , [ a4 , d5 , ] cmn-raw chord e ,
             r , [ b4 , e5 , ] cmn-raw chord , barline ,
             r e , [ g4 , cis5 , ] cmn-raw chord e ,
             r , [ fis4 , d5 , ] cmn-raw chord , barline ,
             r e , [ a4 , d5 , ] cmn-raw chord e cresc-start ,
             r , [ b4 , e5 , ] cmn-raw chord , barline ,
             r e , [ g4 , cis5 , ] cmn-raw chord e ,
             r , [ fis4 , d5 , ] cmn-raw chord fermata ,
             barline ,
             r e , [ fis4 , a4 , ] cmn-raw chord e pp ,
             r , [ d4 , fis4 , a4 , ] cmn-raw chord ,
             barline ,
             r e , [ d4 , g4 , d5 , ] cmn-raw chord e ,
             r , [ d4 , g4 , b4 , ] cmn-raw chord fermata ,
             barline ,
             r e , [ e4 , g4 , c5 , ] cmn-raw chord e ,
             r , [ c4 , g4 , c5 , ] cmn-raw chord ,
             barline ,
             [ g4 , b4 , ] cmn-raw chord e slur-start ,
             [ fis4 , a4 , ] cmn-raw chord slur-end ,
             g4 s staccato beam-start , b4 slur-start ,
             c5 , d5 slur-end beam-end , barline ,
             e5 e staccato slur-start beam-start ,
             e5 s appoggiatura , g5 e sfz slur-end beam-end ,
             c5 e staccato slur-start beam-start ,
             c5 s appoggiatura , e5 e sfz slur-end beam-end ,
             barline ,
             g4 e staccato beam-start ,
             a4 s. slur-start , b4 1/32 dur slur-end beam-end ,
             g4 q , barline ,
           ] 3 repeat-times , ] voice ] with-tonic stem-up ;

! The right-hand lower voice enters only in bar 16;
! spacer rests stand in for the first fifteen bars.
: piano-rh-lower-voice ( -- voice )
    g4 [ [ [ spacer h , barline , spacer h , barline ,
             spacer h , barline , spacer h , barline ,
             spacer h , barline , spacer h , barline ,
             spacer h , barline , spacer h , barline ,
             spacer h , barline , spacer h , barline ,
             spacer h , barline , spacer h , barline ,
             spacer h , barline , spacer h , barline ,
             spacer h , barline ,
             g4 e , fis4 e slur-start , g4 q slur-end ,
             barline ,
           ] 3 repeat-times , ] voice ] with-tonic stem-down ;

: piano-lh-voice ( -- voice )
    g4 [ [ [ g3 e , r , g3 , r , barline ,
             g3 e , r , g3 , r , barline ,
             fis3 e , r , c3 , r , barline ,
             b2 e , r , g2 , r , barline ,
             g3 e , r , g3 , r , barline ,
             g3 e , r , g3 , r , barline ,
             fis3 e , r , g3 , r , barline ,
             a3 e , r , b3 , r , barline ,
             fis3 e , r , g3 , r , barline ,
             a3 e , r , d3 , r e fermata , barline ,
             d3 e , r , c3 forced-accidental , r , barline ,
             b2 e , r , g2 q fermata , barline ,
             c3 e , r , e3 , r , barline ,
             d3 q slur-start , g3 s beam-start , g3 , a3 ,
             b3 slur-end beam-end , barline ,
             c4 e staccato slur-start beam-start ,
             c4 s appoggiatura , e4 e slur-end beam-end ,
             a3 e staccato slur-start beam-start ,
             a3 s appoggiatura , c4 e slur-end beam-end ,
             barline ,
             [ d3 , b3 , ] cmn-raw chord e staccato
             slur-start ,
             [ d3 , c4 , ] cmn-raw chord e ,
             [ g3 , b3 , ] cmn-raw chord q slur-end ,
             barline ,
           ] 3 repeat-times , ] voice ] with-tonic stem-down ;

! The left-hand upper voice has bar 14 only.
: piano-lh-upper-voice ( -- voice )
    g4 [ [ [ spacer h , barline , spacer h , barline ,
             spacer h , barline , spacer h , barline ,
             spacer h , barline , spacer h , barline ,
             spacer h , barline , spacer h , barline ,
             spacer h , barline , spacer h , barline ,
             spacer h , barline , spacer h , barline ,
             spacer h , barline ,
             d4 e slur-start , c4 e slur-end , b3 s ,
             spacer e. , barline ,
             spacer h , barline ,
             spacer h , barline ,
           ] 3 repeat-times , ] voice ] with-tonic stem-up ;

: piece ( -- score )
    vocal-voice 1array treble-staff "Singstimme" named
    piano-rh-voice piano-rh-lower-voice 2array treble-staff
    piano-lh-voice piano-lh-upper-voice 2array bass-staff
    2array piano-staff "Pianoforte" named
    2array choir-group 1array <score>
    g4 >>tonic "major" >>mode { 2 4 } >>time
    "Heidenröslein" score-title
    "Franz Schubert" score-composer
    "D. 257" score-opus
    "indent = 28\\mm" score-paper ;

! --- expected events of one strain: { onset-beats midi
! beats } from the source rendering, accounted as in
! the header ---

: voice-expected ( -- events )
    {
      { 0 71 1/2 } { 1/2 71 1/2 } { 1 71 1/2 } { 3/2 71 1/2 }
      { 2 74 1/4 } { 9/4 72 1/4 } { 5/2 72 1/4 } { 11/4 71 1/4 }
      { 3 69 1 } { 4 69 1/2 } { 9/2 69 1/2 } { 5 71 1/2 }
      { 11/2 72 1/2 } { 6 74 1 } { 7 79 1/2 } { 8 71 1/2 }
      { 17/2 71 1/2 } { 9 71 1/2 } { 19/2 71 1/2 } { 10 74 1/4 }
      { 41/4 73 1/4 } { 21/2 73 1/4 } { 43/4 71 1/4 } { 11 69 1 }
      { 12 74 1/2 } { 25/2 74 1/2 } { 13 76 3/4 } { 55/4 74 1/4 }
      { 14 73 1/4 } { 57/4 74 1/4 } { 29/2 76 1/4 } { 59/4 78 1/4 }
      { 15 74 1 } { 16 74 1/4 } { 65/4 78 1/4 } { 33/2 76 1/4 }
      { 67/4 74 1/4 } { 17 73 1/4 } { 69/4 71 1/4 } { 35/2 70 1/4 }
      { 71/4 71 1/4 } { 18 79 3/4 } { 75/4 73 1/4 } { 19 74 1 }
      { 20 69 1/2 } { 41/2 69 1/2 } { 21 71 1/2 } { 43/2 72 1/2 }
      { 22 74 1/2 } { 45/2 76 1/4 } { 91/4 78 1/4 } { 23 79 1 }
      { 24 76 1/2 } { 49/2 79 1/2 } { 25 72 1/2 } { 51/2 76 1/2 }
      { 26 67 1/2 } { 53/2 71 1/4 } { 107/4 69 1/4 } { 27 67 1 }
    } ;

: rh-expected ( -- events )
    {
      { 1/2 62 1/2 } { 1/2 67 1/2 } { 1/2 71 1/2 } { 3/2 62 1/2 }
      { 3/2 67 1/2 } { 3/2 71 1/2 } { 5/2 64 1/2 } { 5/2 69 1/2 }
      { 5/2 72 1/2 } { 7/2 64 1/2 } { 7/2 69 1/2 } { 7/2 72 1/2 }
      { 9/2 62 1/2 } { 9/2 69 1/2 } { 9/2 72 1/2 } { 11/2 62 1/2 }
      { 11/2 66 1/2 } { 11/2 69 1/2 } { 13/2 62 1/2 } { 13/2 67 1/2 }
      { 13/2 74 1/2 } { 15/2 62 1/2 } { 15/2 67 1/2 } { 15/2 71 1/2 }
      { 17/2 62 1/2 } { 17/2 67 1/2 } { 17/2 71 1/2 } { 19/2 62 1/2 }
      { 19/2 67 1/2 } { 19/2 71 1/2 } { 21/2 64 1/2 } { 21/2 69 1/2 }
      { 21/2 73 1/2 } { 23/2 64 1/2 } { 23/2 69 1/2 } { 23/2 73 1/2 }
      { 25/2 69 1/2 } { 25/2 74 1/2 } { 27/2 71 1/2 } { 27/2 76 1/2 }
      { 29/2 67 1/2 } { 29/2 73 1/2 } { 31/2 66 1/2 } { 31/2 74 1/2 }
      { 33/2 69 1/2 } { 33/2 74 1/2 } { 35/2 71 1/2 } { 35/2 76 1/2 }
      { 37/2 67 1/2 } { 37/2 73 1/2 } { 39/2 66 1/2 } { 39/2 74 1/2 }
      { 41/2 66 1/2 } { 41/2 69 1/2 } { 43/2 62 1/2 } { 43/2 66 1/2 }
      { 43/2 69 1/2 } { 45/2 62 1/2 } { 45/2 67 1/2 } { 45/2 74 1/2 }
      { 47/2 62 1/2 } { 47/2 67 1/2 } { 47/2 71 1/2 } { 49/2 64 1/2 }
      { 49/2 67 1/2 } { 49/2 72 1/2 } { 51/2 60 1/2 } { 51/2 67 1/2 }
      { 51/2 72 1/2 } { 26 67 1/2 } { 26 71 1/2 } { 53/2 66 1/2 }
      { 53/2 69 1/2 } { 27 67 1/4 } { 109/4 71 1/4 } { 55/2 72 1/4 }
      { 111/4 74 1/4 } { 28 76 1/2 } { 57/2 79 1/2 } { 29 72 1/2 }
      { 59/2 76 1/2 } { 30 67 1/2 } { 30 67 1/2 } { 61/2 66 1/2 }
      { 61/2 69 3/8 } { 247/8 71 1/8 } { 31 67 1 } { 31 67 1 }
    } ;

: lh-expected ( -- events )
    {
      { 0 55 1/2 } { 1 55 1/2 } { 2 55 1/2 } { 3 55 1/2 }
      { 4 54 1/2 } { 5 48 1/2 } { 6 47 1/2 } { 7 43 1/2 }
      { 8 55 1/2 } { 9 55 1/2 } { 10 55 1/2 } { 11 55 1/2 }
      { 12 54 1/2 } { 13 55 1/2 } { 14 57 1/2 } { 15 59 1/2 }
      { 16 54 1/2 } { 17 55 1/2 } { 18 57 1/2 } { 19 50 1/2 }
      { 20 50 1/2 } { 21 48 1/2 } { 22 47 1/2 } { 23 43 1 }
      { 24 48 1/2 } { 25 52 1/2 } { 26 50 1 } { 26 62 1/2 }
      { 53/2 60 1/2 } { 27 55 1/4 } { 27 59 1/4 } { 109/4 55 1/4 }
      { 55/2 57 1/4 } { 111/4 59 1/4 } { 28 60 1/2 } { 57/2 64 1/2 }
      { 29 57 1/2 } { 59/2 60 1/2 } { 30 50 1/2 } { 30 59 1/2 }
      { 61/2 50 1/2 } { 61/2 60 1/2 } { 31 55 1 } { 31 59 1 }
    } ;

! One strain is 32 beats; the tables expand over the
! three verses.
:: expanded ( events -- events' )
    3 <iota> [| pass |
        events [| event |
            event first pass 32 * + event second event third
            3array ] map
    ] map concat ;

! --- checks ---

! Sounding ratio to nearest MIDI number; A4 sounds at
! ratio 5/3 under the G anchor, so 69 anchors there.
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

! All authored events of a score, walking into repeat
! bodies and tuplets (the strain is written once).
DEFER: flatten-events

:: flatten-event ( event -- events )
    {
        { [ event repeat-section? ]
          [ event body>> flatten-events
            event alternatives>> [ flatten-events ] map
            concat append ] }
        { [ event tuplet-group? ]
          [ event events>> flatten-events ] }
        [ event 1array ]
    } cond ;

: flatten-events ( events -- events' )
    [ flatten-event ] map concat ;

: score-events ( score -- events )
    score-voices [ bars>> [ events>> ] map concat ] map
    concat flatten-events ;

DEFER: event-pitches

:: event-pitches ( event -- pitches )
    {
        { [ event note-event? ] [ event pitch>> 1array ] }
        { [ event chord-event? ]
          [ event heads>> [ pitch>> ] map ] }
        [ { } ]
    } cond ;

: score-spelling ( score -- triples )
    score-events [ event-pitches ] map concat
    [ { [ step>> ] [ semi>> ] [ ratio>> ] } cleave 3array ]
    map sort ;

:: (event-mark-kinds) ( event -- kinds )
    event dup note-event? swap rest-event? or
    event chord-event? or [
        event marks>> [ kind>> ] map :> kinds!
        event chord-event? [
            kinds event heads>> [ marks>> ] map concat
            [ kind>> "tie" = not ] filter [ kind>> ] map
            append kinds!
        ] when
        kinds
    ] [ { } ] if ;

: score-mark-kinds ( score -- kinds )
    score-events [ (event-mark-kinds) ] map concat sort ;

: score-lyrics ( score -- seq )
    score-events
    [ dup note-event? swap chord-event? or ] filter
    [ marks>> [ kind>> "lyric" = ] filter
      [ value>> { [ verse>> ] [ text>> ] [ syllabic>> ]
                  [ extend>> ] } cleave 4array ] map ]
    map concat [ first3 3array ] sort-by ;

! --- MIDI readback: the performance layer doubles each
! fermata event and inserts the extra time score-wide
! (fermatas at one onset insert once, the largest extra
! winning), and halves staccato durations. The breath
! gaps are absorbed by the following rests, so no voice
! shifts. Expected ticks are at 960 per beat. ---

! { onset extra } per strain, merged by onset: voice
! fermata at 19 and 23, right-hand chord at 39/2 and
! 47/2, left hand at 39/2 (rest) and 23 (bass note).
: fermata-specs ( -- specs )
    { { 19 1 } { 39/2 1/2 } { 23 1 } { 47/2 1/2 } } ;

:: expanded-fermatas ( -- specs )
    3 <iota> [| pass |
        fermata-specs [ dup first pass 32 * + swap second
            2array ]
        map
    ] map concat ;

:: fermata-shift ( specs point -- shift )
    specs [ first point < ] filter [ second ] map sum ;

! Staccato events of one strain as { onset midi beats }
! (the bar-16 right-hand g4 is one of the two unisons;
! beats tells it from the voice g4 at beat 27).
: staccato-specs ( -- specs )
    { { 27 67 1/4 } { 28 76 1/2 } { 29 72 1/2 }
      { 30 67 1/2 } { 28 60 1/2 } { 29 57 1/2 }
      { 30 50 1/2 } { 30 59 1/2 } } ;

:: staccato? ( onset midi beats -- ? )
    onset 32 mod midi beats 3array staccato-specs
    member? ;

:: midi-event ( specs event -- event' )
    event first3 :> beats :> midi :> onset
    onset midi beats staccato? [ beats 2 / ]
    [ beats ] if
    :> sounding
    onset specs onset fermata-shift + 960 *
    midi
    onset sounding + dup specs swap fermata-shift +
    onset specs onset fermata-shift + - 960 * 3array ;

:: midi-expected ( -- events )
    voice-expected rh-expected append lh-expected append
    expanded :> events
    events [ expanded-fermatas swap midi-event ] map ;

! The duplicate unison g4 at beat 30 is not staccato;
! midi-event halves both copies, so one copy is put
! back to its written length here.
:: (fix-unison) ( events pass -- events' )
    33 pass 35 * + 960 * :> onset
    events [ onset 67 240 3array = ] find drop
    events remove-nth
    onset 67 480 3array suffix ;

: midi-expected-fixed ( -- events )
    midi-expected 3 <iota>
    [ (fix-unison) ] each ;

:: write-output ( string name -- )
    string "~/workspace/your_files/schubert-heidenroeslein-"
    name append utf8 set-file-contents
    "wrote ~/workspace/your_files/schubert-heidenroeslein-"
    write name print ;

:: main ( -- )
    piece >lilypond print nl
    "Voice (3 verses)" piece 0 extract-part sounding-midi
    voice-expected expanded compare
    "Piano (3 verses)" piece 1 extract-part sounding-midi
    rh-expected lh-expected append expanded compare
    "validation" piece validate-score empty? verdict
    piece :> orig
    orig >musicxml musicxml>notation-score :> back
    "MusicXML sounding"
    orig >sounding back >sounding = verdict
    "MusicXML spelling"
    orig score-spelling back score-spelling = verdict
    "MusicXML marks"
    orig score-mark-kinds back score-mark-kinds = verdict
    "MusicXML lyrics (3 verses)"
    orig score-lyrics back score-lyrics = verdict
    ! MusicXML does not carry the paper setting, the
    ! appoggiatura/grace distinction, or mark order on
    ! an event, so the re-imported LilyPond differs in
    ! those documented losses only (CORRESPONDENCE.md).
    orig score>factor-program :> program
    program ( -- ) eval
    "score" "emitted-score" lookup-word
    execute( -- score ) :> emitted
    "emit sounding"
    orig >sounding emitted >sounding = verdict
    "emit lilypond"
    orig >lilypond emitted >lilypond = verdict
    "emit idempotent"
    program emitted score>factor-program = verdict
    "emit program bytes: " write program length .
    orig score>factor-program/factored :> factored
    factored ( -- ) eval
    "factored sounding"
    orig >sounding
    "score" "emitted-score" lookup-word
    execute( -- score ) >sounding = verdict
    "factored program bytes: " write factored length .
    "parts" orig score-part-names
    { "Singstimme" "Pianoforte" } = verdict
    "ABC lyric lines"
    orig >abc "w:" swap subseq? verdict
    orig >lilypond "\\version \"2.24.4\"\n" swap append
    "score.ly" write-output
    orig >musicxml "score.musicxml" write-output
    orig "~/workspace/your_files/schubert-heidenroeslein-ji.mid"
    write-midi-file
    "wrote ~/workspace/your_files/schubert-heidenroeslein-ji.mid"
    print
    "MIDI readback"
    "~/workspace/your_files/schubert-heidenroeslein-ji.mid"
    file>voices concat
    midi-expected-fixed compare ;

MAIN: main
