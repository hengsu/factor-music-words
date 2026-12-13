! Turkish March (Rondo alla Turca, K. 331 iii), full score:
! all 128 bars per hand converted from the verified event data
! in turkish-march.factor (1,614 events) into the notation
! model by music.notation.from-events, then verified event by
! event and written as just-intonation MIDI.
!
! Spelling: sharps with B flat (cis, dis, fis, gis, bes) in
! the right hand. In the left hand pitch class 3 is E flat
! (F-major episode and the chromatic Eb in the A-major octave
! episode), except in bars 32-39 (the A-major Alberti phrase)
! where it is D sharp. Key signature follows the standard
! edition: A minor (no sharps or flats) for the refrain and
! the C-major/F-major episodes, three sharps for the A-major
! sections. In bar-container indices (0 is the pickup) the
! changes fall at 24 (A major octave episode), 64 (A-minor
! refrain returns) and 88 (A major to the end) -- exactly
! where C sharp enters, leaves, and re-enters the data.
! single A tonic (triadic tuning), which anchors A4 = 440 in
! the MIDI export; C-major and F-major passages take their
! comma placement from A, e.g. F is 4/3 and Eb is 32/27 while
! D sharp is 75/64 -- enharmonics stay distinct.
!
! Ornaments: events shorter than a 32nd note (10/32/43-tick
! realizations in the data) become grace notes before the next
! main onset and are excluded from the comparison. Main notes
! whose ends were stolen by those realizations snap up to the
! 32nd grid; the comparison applies the same normalization to
! the source data and counts both adjustments.
!
! Run from the repo root:
!   factor -roots=$PWD examples/turkish-march-full-notation.factor
! Prints the LilyPond score and the MATCH verdicts, and writes
! turkish-march-full-ji.mid in the current directory.
USING: accessors arrays assocs combinators io kernel locals make
       math math.parser music.notation music.notation.forms
       music.notation.from-events music.notation.lilypond
       music.notation.midi music.notation.model
       music.notation.pitches parser prettyprint sequences sets
       sorting syntax vectors vocabs.loader ;
IN: turkish-march.full-notation

<< "examples/turkish-march.factor" run-file >>
USE: turkish-march

! --- spelling and conversion ---

: rh-spelling ( midi bar -- letter alter ) sharp-spelling ;

:: lh-spelling ( midi bar -- letter alter )
    midi 12 mod 3 = [
        bar 32 >= bar 40 < and [ 1 1 ] [ 2 -1 ] if
    ] [ midi bar sharp-spelling ] if ;

! Key-signature changes at the A-major sections and the
! A-minor return (see header). Every voice carries them;
! engraving prints each once per staff.
: with-key-changes ( voices -- voices' )
    [ 24 a3 "major" key-change-at
      64 a3 "minor" key-change-at
      88 a3 "major" key-change-at ] map ;

: rh-voices ( -- voices )
    rh [ rh-spelling ] a3 <event-config> event-bars>voices
    with-key-changes ;

: lh-voices ( -- voices )
    lh [ lh-spelling ] a3 <event-config> event-bars>voices
    with-key-changes ;

: piece ( -- score )
    rh-voices treble-staff
    lh-voices bass-staff 2array piano-staff 1array <score>
    a3 >>tonic "minor" >>mode { 2 4 } >>time 1/4 pickup
    "Rondo alla Turca" score-title
    "Wolfgang Amadeus Mozart" score-composer ;

! --- expected events, normalized as the converter does ---

: grace-realization? ( event -- ? ) third 48 < ;

:: normalized-event ( event offset -- event' )
    event first3 :> dur :> midi :> start
    offset start + midi
    start dur + 47 + 48 /i 48 * start - 3array ;

:: expected-events ( bars -- events )
    bars [| bar-events index |
        index zero? [ 0 ] [ 768 index * 384 - ] if :> offset
        bar-events [ grace-realization? not ] filter
        [ offset normalized-event ] map
    ] map-index concat ;

: count-graces ( bars -- n )
    concat [ grace-realization? ] count ;

: count-adjusted ( bars -- n )
    concat [ dup grace-realization? not
             swap dup first swap third + 48 mod 0 > and ] count ;

! --- actual events from the notation model ---
! Walk voices in ticks, merging ties by MIDI number; grace
! notes do not sound. MIDI comes from spelling (semi).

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
        { [ event grace-event? ] [ ] }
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

:: voices-events ( voices -- events )
    0 V{ } clone H{ } clone walk-state boa :> state
    voices [| voice |
        state 0 >>onset drop
        state H{ } clone >>pending drop
        voice bars>> [ events>> ] map concat
        [ state swap walk-event ] each
    ] each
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

:: report-counts ( name bars -- )
    name write ": " write
    bars concat length number>string write " source events, " write
    bars count-graces number>string write
    " grace realizations excluded, " write
    bars count-adjusted number>string write
    " stolen ends snapped" print ;

:: report-fold ( name voices -- )
    name write " fold-repeats bar containers: " write
    voices [ bars>> length number>string ] map " + " join write
    " -> " write
    voices [ fold-repeats bars>> length number>string ] map
    " + " join print ;

piece >lilypond print
"RH" rh report-counts
"LH" lh report-counts
"RH" rh-voices voices-events rh expected-events compare
"LH" lh-voices voices-events lh expected-events compare
"RH" rh-voices report-fold
"LH" lh-voices report-fold
piece "turkish-march-full-ji.mid" write-midi-file
"wrote turkish-march-full-ji.mid" print
