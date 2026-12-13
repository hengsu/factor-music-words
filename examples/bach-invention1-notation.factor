! Bach Invention No. 1 in C major, BWV 772: the second
! real-piece validation of music.notation, after the
! Turkish March. Two-voice counterpoint, 22 bars of 4/4,
! one voice per staff as in the source edition.
!
! Source: Mutopia Project edition by jeff covey (source
! Bach-Gesellschaft), LilyPond and MIDI files
!   https://www.mutopiaproject.org/ftp/BachJS/BWV772/bach-invention-01/bach-invention-01.ly
!   https://www.mutopiaproject.org/ftp/BachJS/BWV772/bach-invention-01/bach-invention-01.mid
! Typeset edition licensed Creative Commons
! Attribution-ShareAlike 3.0; the composition is public
! domain. The event bars below are the MIDI notes (384
! ticks per quarter, ties merged, rests as gaps), checked
! note for note against the LilyPond source: spelling,
! ornaments, forced accidentals and clef changes were read
! from the .ly file and agree with the MIDI pitches.
!
! Conversion mirrors the Turkish March full score:
! music.notation.from-events with sharp-spelling (the
! edition's chromatics are exactly fis, cis, gis and bes),
! a single C tonic with triadic tuning for the whole piece
! although it touches G major, A minor and D minor, and
! the edition's single C-major key signature (no key
! changes; chromatic notes carry accidentals). Comma
! placement therefore comes from C: D is 10/9, F sharp
! 45/32, C sharp 25/24, G sharp 25/16, B flat 7/4 (the
! harmonic seventh), A 5/3. The MIDI anchor is A4 = 440,
! so C4 sounds at 264 Hz.
!
! Marks the event data cannot carry are restored from the
! edition by position: prall (bars 1, 2, 6, 8 RH), mordent
! (bar 5 RH, bar 13 LH), the forced naturals b! (bar 11
! RH, against the other staff's bes) and g! (bar 13 LH,
! after gis), and the final chord's arpeggio and fermata
! in both staves. The MIDI performance layer realizes
! the ornaments (prall/mordent segments, arpeggio
! stagger) and the fermata stretches the final chord;
! the readback comparison accounts for both, while the
! notation sounding comparison above stays at the
! written 458 events.
!
! Staff assignment follows the edition: voice 1 treble,
! voice 2 bass, except that voice 2 rises into treble
! clef for bars 9-12 (its line crosses above middle C).
! The edition changes clef mid-bar in bar 9, after the
! first sixteenth (g,16[ \clef "treble" g' ...), and
! back at the head of bar 13; the mid-bar change is a
! clef-change marker in the bar's event sequence.
!
! Run from the repo root:
!   factor -roots=$PWD examples/bach-invention1-notation.factor
! Prints the LilyPond score and the MATCH verdicts, and
! writes bach-invention1-ji.mid and
! bach-invention1-emitted.factor in the current directory.
USING: accessors arrays assocs combinators eval io
       io.encodings.utf8
       io.files kernel locals make math math.parser music.midi
       music.notation music.notation.emit
       music.notation.from-events music.notation.from-musicxml
       music.notation.lilypond music.notation.midi
       music.notation.model music.notation.musicxml
       music.notation.pitches music.notation.sounding
       prettyprint sequences sets sorting splitting vocabs words ;
IN: bach-invention1.notation

! --- source events: { start midi dur } ticks, per bar ---

: rh-bars ( -- bars )
    {
      { { 96 60 96 } { 192 62 96 } { 288 64 96 } { 384 65 96 } { 480 62 96 } { 576 64 96 } { 672 60 96 } { 768 67 192 } { 960 72 192 } { 1152 71 192 } { 1344 72 192 } }  ! 1
      { { 0 74 96 } { 96 67 96 } { 192 69 96 } { 288 71 96 } { 384 72 96 } { 480 69 96 } { 576 71 96 } { 672 67 96 } { 768 74 192 } { 960 79 192 } { 1152 77 192 } { 1344 79 192 } }  ! 2
      { { 0 76 96 } { 96 81 96 } { 192 79 96 } { 288 77 96 } { 384 76 96 } { 480 79 96 } { 576 77 96 } { 672 81 96 } { 768 79 96 } { 864 77 96 } { 960 76 96 } { 1056 74 96 } { 1152 72 96 } { 1248 76 96 } { 1344 74 96 } { 1440 77 96 } }  ! 3
      { { 0 76 96 } { 96 74 96 } { 192 72 96 } { 288 71 96 } { 384 69 96 } { 480 72 96 } { 576 71 96 } { 672 74 96 } { 768 72 96 } { 864 71 96 } { 960 69 96 } { 1056 67 96 } { 1152 66 96 } { 1248 69 96 } { 1344 67 96 } { 1440 71 96 } }  ! 4
      { { 0 69 192 } { 192 62 192 } { 384 72 288 } { 672 74 96 } { 768 71 96 } { 864 69 96 } { 960 67 96 } { 1056 66 96 } { 1152 64 96 } { 1248 67 96 } { 1344 66 96 } { 1440 69 96 } }  ! 5
      { { 0 67 96 } { 96 71 96 } { 192 69 96 } { 288 72 96 } { 384 71 96 } { 480 74 96 } { 576 72 96 } { 672 76 96 } { 768 74 96 } { 864 71 48 } { 912 72 48 } { 960 74 96 } { 1056 79 96 } { 1152 71 192 } { 1344 69 96 } { 1440 67 96 } }  ! 6
      { { 0 67 192 } { 864 67 96 } { 960 69 96 } { 1056 71 96 } { 1152 72 96 } { 1248 69 96 } { 1344 71 96 } { 1440 67 96 } }  ! 7
      { { 0 66 192 } { 864 69 96 } { 960 71 96 } { 1056 72 96 } { 1152 74 96 } { 1248 71 96 } { 1344 72 96 } { 1440 69 96 } }  ! 8
      { { 0 71 192 } { 864 74 96 } { 960 72 96 } { 1056 71 96 } { 1152 69 96 } { 1248 72 96 } { 1344 71 96 } { 1440 74 96 } }  ! 9
      { { 0 72 192 } { 864 76 96 } { 960 74 96 } { 1056 72 96 } { 1152 71 96 } { 1248 74 96 } { 1344 73 96 } { 1440 76 96 } }  ! 10
      { { 0 74 192 } { 192 73 192 } { 384 74 192 } { 576 76 192 } { 768 77 192 } { 960 69 192 } { 1152 71 192 } { 1344 73 192 } }  ! 11
      { { 0 74 192 } { 192 66 192 } { 384 68 192 } { 576 69 192 } { 768 71 192 } { 960 72 192 } { 1152 74 480 } }  ! 12
      { { 96 64 96 } { 192 66 96 } { 288 68 96 } { 384 69 96 } { 480 66 96 } { 576 68 96 } { 672 64 96 } { 768 76 96 } { 864 74 96 } { 960 72 96 } { 1056 76 96 } { 1152 74 96 } { 1248 72 96 } { 1344 71 96 } { 1440 74 96 } }  ! 13
      { { 0 72 96 } { 96 81 96 } { 192 80 96 } { 288 83 96 } { 384 81 96 } { 480 76 96 } { 576 77 96 } { 672 74 96 } { 768 68 96 } { 864 77 96 } { 960 76 96 } { 1056 74 96 } { 1152 72 192 } { 1344 71 96 } { 1440 69 96 } }  ! 14
      { { 0 69 96 } { 96 81 96 } { 192 79 96 } { 288 77 96 } { 384 76 96 } { 480 79 96 } { 576 77 96 } { 672 81 96 } { 768 79 864 } }  ! 15
      { { 96 76 96 } { 192 77 96 } { 288 79 96 } { 384 81 96 } { 480 77 96 } { 576 79 96 } { 672 76 96 } { 768 77 864 } }  ! 16
      { { 96 79 96 } { 192 77 96 } { 288 76 96 } { 384 74 96 } { 480 77 96 } { 576 76 96 } { 672 79 96 } { 768 77 864 } }  ! 17
      { { 96 74 96 } { 192 76 96 } { 288 77 96 } { 384 79 96 } { 480 76 96 } { 576 77 96 } { 672 74 96 } { 768 76 864 } }  ! 18
      { { 96 72 96 } { 192 74 96 } { 288 76 96 } { 384 77 96 } { 480 74 96 } { 576 76 96 } { 672 72 96 } { 768 74 96 } { 864 76 96 } { 960 77 96 } { 1056 79 96 } { 1152 81 96 } { 1248 77 96 } { 1344 79 96 } { 1440 76 96 } }  ! 19
      { { 0 77 96 } { 96 79 96 } { 192 81 96 } { 288 83 96 } { 384 84 96 } { 480 81 96 } { 576 83 96 } { 672 79 96 } { 768 84 192 } { 960 79 192 } { 1152 76 192 } { 1344 74 96 } { 1440 72 96 } }  ! 20
      { { 0 72 96 } { 96 70 96 } { 192 69 96 } { 288 67 96 } { 384 65 96 } { 480 69 96 } { 576 67 96 } { 672 70 96 } { 768 69 96 } { 864 71 96 } { 960 72 96 } { 1056 64 96 } { 1152 62 96 } { 1248 72 96 } { 1344 65 96 } { 1440 71 96 } }  ! 21
      { { 0 64 1536 } { 0 67 1536 } { 0 72 1536 } }  ! 22
    } ;

: lh-bars ( -- bars )
    {
      { { 864 48 96 } { 960 50 96 } { 1056 52 96 } { 1152 53 96 } { 1248 50 96 } { 1344 52 96 } { 1440 48 96 } }  ! 1
      { { 0 55 192 } { 192 43 192 } { 864 55 96 } { 960 57 96 } { 1056 59 96 } { 1152 60 96 } { 1248 57 96 } { 1344 59 96 } { 1440 55 96 } }  ! 2
      { { 0 60 192 } { 192 59 192 } { 384 60 192 } { 576 62 192 } { 768 64 192 } { 960 55 192 } { 1152 57 192 } { 1344 59 192 } }  ! 3
      { { 0 60 192 } { 192 52 192 } { 384 54 192 } { 576 55 192 } { 768 57 192 } { 960 59 192 } { 1152 60 480 } }  ! 4
      { { 96 50 96 } { 192 52 96 } { 288 54 96 } { 384 55 96 } { 480 52 96 } { 576 54 96 } { 672 50 96 } { 768 55 192 } { 960 47 192 } { 1152 48 192 } { 1344 50 192 } }  ! 5
      { { 0 52 192 } { 192 54 192 } { 384 55 192 } { 576 52 192 } { 768 47 288 } { 1056 48 96 } { 1152 50 192 } { 1344 38 192 } }  ! 6
      { { 96 43 96 } { 192 45 96 } { 288 47 96 } { 384 48 96 } { 480 45 96 } { 576 47 96 } { 672 43 96 } { 768 50 192 } { 960 55 192 } { 1152 54 192 } { 1344 55 192 } }  ! 7
      { { 0 57 96 } { 96 50 96 } { 192 52 96 } { 288 54 96 } { 384 55 96 } { 480 52 96 } { 576 54 96 } { 672 50 96 } { 768 57 192 } { 960 62 192 } { 1152 60 192 } { 1344 62 192 } }  ! 8
      { { 0 55 96 } { 96 67 96 } { 192 65 96 } { 288 64 96 } { 384 62 96 } { 480 65 96 } { 576 64 96 } { 672 67 96 } { 768 65 192 } { 960 64 192 } { 1152 65 192 } { 1344 62 192 } }  ! 9
      { { 0 64 96 } { 96 69 96 } { 192 67 96 } { 288 65 96 } { 384 64 96 } { 480 67 96 } { 576 65 96 } { 672 69 96 } { 768 67 192 } { 960 65 192 } { 1152 67 192 } { 1344 64 192 } }  ! 10
      { { 0 65 96 } { 96 70 96 } { 192 69 96 } { 288 67 96 } { 384 65 96 } { 480 69 96 } { 576 67 96 } { 672 70 96 } { 768 69 96 } { 864 67 96 } { 960 65 96 } { 1056 64 96 } { 1152 62 96 } { 1248 65 96 } { 1344 64 96 } { 1440 67 96 } }  ! 11
      { { 0 65 96 } { 96 64 96 } { 192 62 96 } { 288 60 96 } { 384 59 96 } { 480 62 96 } { 576 60 96 } { 672 64 96 } { 768 62 96 } { 864 60 96 } { 960 59 96 } { 1056 57 96 } { 1152 56 96 } { 1248 59 96 } { 1344 57 96 } { 1440 60 96 } }  ! 12
      { { 0 59 192 } { 192 52 192 } { 384 62 288 } { 672 64 96 } { 768 60 96 } { 864 59 96 } { 960 57 96 } { 1056 55 96 } { 1152 54 96 } { 1248 57 96 } { 1344 56 96 } { 1440 59 96 } }  ! 13
      { { 0 57 96 } { 96 60 96 } { 192 59 96 } { 288 62 96 } { 384 60 96 } { 480 64 96 } { 576 62 96 } { 672 65 96 } { 768 64 192 } { 960 57 192 } { 1152 64 192 } { 1344 52 192 } }  ! 14
      { { 0 57 192 } { 192 45 192 } { 864 64 96 } { 960 62 96 } { 1056 60 96 } { 1152 59 96 } { 1248 62 96 } { 1344 61 96 } { 1440 64 96 } }  ! 15
      { { 0 62 864 } { 864 57 96 } { 960 59 96 } { 1056 60 96 } { 1152 62 96 } { 1248 59 96 } { 1344 60 96 } { 1440 57 96 } }  ! 16
      { { 0 59 864 } { 864 62 96 } { 960 60 96 } { 1056 59 96 } { 1152 57 96 } { 1248 60 96 } { 1344 59 96 } { 1440 62 96 } }  ! 17
      { { 0 60 864 } { 864 55 96 } { 960 57 96 } { 1056 58 96 } { 1152 60 96 } { 1248 57 96 } { 1344 58 96 } { 1440 55 96 } }  ! 18
      { { 0 57 192 } { 192 58 192 } { 384 57 192 } { 576 55 192 } { 768 53 192 } { 960 62 192 } { 1152 60 192 } { 1344 58 192 } }  ! 19
      { { 0 57 192 } { 192 65 192 } { 384 64 192 } { 576 62 192 } { 768 64 96 } { 864 50 96 } { 960 52 96 } { 1056 53 96 } { 1152 55 96 } { 1248 52 96 } { 1344 53 96 } { 1440 50 96 } }  ! 20
      { { 0 52 192 } { 192 48 192 } { 384 50 192 } { 576 52 192 } { 768 53 96 } { 864 50 96 } { 960 52 96 } { 1056 53 96 } { 1152 55 192 } { 1344 43 192 } }  ! 21
      { { 0 36 1536 } { 0 48 1536 } }  ! 22
    } ;

! --- conversion ---

: config ( -- config )
    [ sharp-spelling ] c4 <event-config>
    1536 >>bar-ticks 1536 >>pickup-ticks ;

! Restore a mark the event data cannot carry, on the event
! starting at onset ticks within the given 0-based bar.
:: mark-at ( voice bar-index onset kind -- voice )
    bar-index voice bars>> nth events>> :> events
    0 :> cursor! f :> done!
    events [| event |
        done [ ] [
            cursor onset = [
                event dup marks>> kind <mark> suffix
                >>marks drop
                t done!
            ] when
        ] if
        event duration>> 1536 * cursor + cursor!
    ] each
    done [ "no event at mark position" throw ] unless
    voice ;

: rh-voice ( -- voice )
    rh-bars config event-bars>voices first
    0 1152 "prall" mark-at
    1 1152 "prall" mark-at
    4 384 "mordent" mark-at
    5 1152 "prall" mark-at
    7 0 "prall" mark-at
    10 1152 "forced-accidental" mark-at
    21 0 "fermata" mark-at
    21 0 "arpeggio" mark-at ;

: lh-voice ( -- voice )
    lh-bars config event-bars>voices first
    8 1 "treble" clef-change-at-event
    12 "bass" clef-change-at
    12 384 "mordent" mark-at
    12 1056 "forced-accidental" mark-at
    21 0 "arpeggio" mark-at
    21 0 "fermata" mark-at ;

: piece ( -- score )
    rh-voice 1array treble-staff
    lh-voice 1array bass-staff 2array piano-staff 1array <score>
    c4 >>tonic "major" >>mode { 4 4 } >>time
    "Invention No. 1 in C major" score-title
    "Johann Sebastian Bach" score-composer
    "BWV 772" score-opus ;

! --- expected events from the source data ---

:: expected-events ( bars -- events )
    bars [| bar-events index |
        bar-events [| event |
            event first3 :> dur :> midi :> start
            index 1536 * start + midi dur 3array
        ] map
    ] map-index concat ;

! --- actual events from the notation model: walk voices in
! ticks, merging ties by MIDI number (as in the Turkish
! March example). MIDI comes from spelling (semi).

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

! --- spelling and mark-kind multisets, for round-trips ---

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

! --- MIDI readback: 384 -> 960 ticks, ornaments realized
! by the performance layer (each prall/mordent adds two
! segments: 458 written events become 470), final chord
! arpeggiated and doubled by the fermata ---

! { start midi neighbor short } in source ticks for the
! six realized ornaments (short = segment length).
: ornament-specs ( -- specs )
    { { 1152 71 72 48 } { 2688 77 79 48 }
      { 6528 72 71 72 } { 8832 71 72 48 }
      { 10752 66 67 48 } { 18816 62 60 72 } } ;

:: expand-ornament ( event -- events )
    event first3 :> dur :> midi :> start
    ornament-specs
    [ first start = ] filter [ second midi = ] filter
    ?first :> spec
    spec [
        spec third :> neighbor
        spec fourth :> short
        start midi short 3array
        start short + neighbor short 3array
        start short 2 * + midi dur short 2 * - 3array
        3array
    ] [ event 1array ] if ;

! Arpeggio stagger of the final chord heads, in 960-ppq
! ticks by MIDI number (bottom-to-top per staff).
: final-stagger ( midi -- ticks )
    H{ { 36 0 } { 48 30 } { 64 0 } { 67 30 } { 72 60 } }
    at 0 or ;

:: midi-expected ( -- events )
    rh-bars expected-events lh-bars expected-events append
    [ expand-ornament ] map concat
    [| event |
        event first3 :> dur :> midi :> start
        start 32256 = [
            midi final-stagger :> stagger
            start 5 * 2 / stagger + midi
            dur 2 * 5 * 2 / stagger - 3array
        ] [
            start 5 * 2 / midi dur 5 * 2 / 3array
        ] if
    ] map ;

! --- MusicXML and emit round-trips ---

:: musicxml-check ( -- )
    piece :> orig
    orig >musicxml musicxml>notation-score :> back
    "MusicXML sounding"
    orig >sounding back >sounding = verdict
    "MusicXML spelling"
    orig score-spelling back score-spelling = verdict
    "MusicXML marks"
    orig score-mark-kinds back score-mark-kinds = verdict ;

:: run-emitted ( string -- score )
    string ( -- ) eval
    "score" "emitted-score" lookup-word execute( -- score ) ;

:: emit-check ( -- )
    piece :> orig
    orig score>factor-program :> program
    program "bach-invention1-emitted.factor" utf8
    set-file-contents
    program run-emitted :> rebuilt
    "emit program: " write program length number>string write
    " bytes, " write
    program split-lines length number>string write
    " lines -> bach-invention1-emitted.factor" print
    "emit sounding"
    orig >sounding rebuilt >sounding = verdict
    "emit lilypond"
    orig >lilypond rebuilt >lilypond = verdict
    "emit re-emission identical"
    rebuilt score>factor-program program = verdict ;

:: validate-check ( -- )
    piece validate-score :> issues
    "validate errors: " write
    issues [ severity>> "error" = ] count
    number>string write ", warnings: " write
    issues [ severity>> "warning" = ] count
    number>string print ;

! MAIN: so other demos can run-file this and reuse piece
! without running the checks.
:: main ( -- )
    piece >lilypond print
    "RH" rh-voice voice-events rh-bars expected-events compare
    "LH" lh-voice voice-events lh-bars expected-events compare
    validate-check
    piece "bach-invention1-ji.mid" write-midi-file
    "wrote bach-invention1-ji.mid" print
    "MIDI readback"
    "bach-invention1-ji.mid" file>voices concat
    midi-expected compare
    musicxml-check
    emit-check ;
MAIN: main
