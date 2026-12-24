! Factor Music Words -- orchestration support.
!
! Dovetailing and part distribution (Open Music Theory v2,
! orchestration): hand a single line over between parts
! with an overlap bar so the join is covered, distribute
! a chord over a section so each part stays in range and
! the section is self-complete, and split a line into
! attack and sustain layers. Ranges are practical sounding
! ranges (not extremes, not written pitch for transposing
! instruments), a deliberately minimal table: extend it
! with the instruments actually used rather than
! maintaining an exhaustive catalogue. Assignment is by
! sounding semi, so it is tuning-table independent; the
! ratios of the assigned pitches are whatever the model
! already carries.
USING: accessors arrays assocs combinators kernel locals
       math math.order music.notation.model sequences
       sets sorting ;
IN: music.notation.orchestrate

! Practical sounding range in spelling coordinates:
! step (C4 = 28) and semi (C4 = 0) of the lowest and
! highest usable pitch.
TUPLE: part-range low-step low-semi high-step high-semi ;

: instrument-names ( -- names )
    { "flute" "oboe" "clarinet" "bassoon" "horn"
      "trumpet" "trombone" "violin" "viola" "cello"
      "double-bass" "soprano" "alto" "tenor" "bass" } ;

! Ranges: flute C4-D7, oboe Bb3-A6, clarinet D3-C6
! (sounding), bassoon Bb1-E4, horn F2-C5 (sounding),
! trumpet F#3-C6 (sounding), trombone E2-Bb4,
! violin G3-A6, viola C3-E6, cello C2-C6,
! double-bass E1-C4 (sounding), voices C4-C6 / F3-F5 /
! C3-C5 / F2-F4.
: instrument-range ( name -- range )
    H{
        { "flute" { 28 0 50 38 } }
        { "oboe" { 27 -2 47 33 } }
        { "clarinet" { 22 -10 42 24 } }
        { "bassoon" { 13 -26 30 4 } }
        { "horn" { 17 -19 35 12 } }
        { "trumpet" { 24 -6 42 24 } }
        { "trombone" { 16 -20 34 10 } }
        { "violin" { 25 -5 47 33 } }
        { "viola" { 21 -12 44 28 } }
        { "cello" { 14 -24 42 24 } }
        { "double-bass" { 9 -32 28 0 } }
        { "soprano" { 28 0 42 24 } }
        { "alto" { 24 -7 38 17 } }
        { "tenor" { 21 -12 35 12 } }
        { "bass" { 17 -19 31 5 } }
    } at dup [ "unknown instrument" throw ] unless
    first4 part-range boa ;

:: pitch-in-range? ( pitch range -- ? )
    pitch semi>> range low-semi>> >=
    pitch semi>> range high-semi>> <= and ;

<PRIVATE

: (event-pitches) ( event -- pitches )
    {
        { [ dup note-event? ] [ pitch>> 1array ] }
        { [ dup chord-event? ]
          [ heads>> [ head-pitch ] map sift ] }
        { [ dup tuplet-group? ]
          [ events>> [ (event-pitches) ] map concat ] }
        [ drop { } ]
    } cond ;

: (bar-pitches) ( bar -- pitches )
    events>> [ (event-pitches) ] map concat ;

:: (candidates) ( bar parts -- indices )
    bar (bar-pitches) :> pitches
    parts [| name index |
        pitches [ name instrument-range pitch-in-range? ]
        all? [ index ] [ f ] if
    ] map-index sift ;

:: (choose) ( candidates previous -- index/f )
    {
        { [ candidates empty? ] [ f ] }
        { [ previous candidates member? ] [ previous ] }
        [ candidates first ]
    } cond ;

:: (rest-bar) ( b -- bar' )
    b bar-total { } rest-event boa 1array
    b attributes>> bar boa ;

! Bar i sounds in part p when the plan assigns it there,
! or when it is the first bar of a new segment and p held
! the previous bar: the outgoing part overlaps the join.
:: (sounds?) ( plan index part -- ? )
    index plan nth part =
    index 0 > [
        index plan nth index 1 - plan nth =
        [ f ] [ index 1 - plan nth part = ] if
    ] [ f ] if or ;

:: (part-voice) ( voice plan part -- voice' )
    voice bars>> [| bar index |
        plan index part (sounds?) [ bar ] [ bar (rest-bar) ] if
    ] map-index voice stem>> voice-part boa ;

PRIVATE>

! dovetail-plan: one entry per bar, the index into parts
! that takes the bar, or f when no part's range covers
! it (reported, not hidden). Continuity wins: the
! previous part keeps the line while it can, so handovers
! happen only where the range forces them. An empty bar
! (rests only) stays with the previous part.
:: dovetail-plan ( voice parts -- plan )
    f :> previous!
    voice bars>> [| bar |
        bar parts (candidates) previous (choose) :> chosen
        chosen [ previous! ] when* chosen
    ] map ;

! dovetail-voice: realize the plan as one voice-part per
! part, same bar count as the line. The outgoing part
! also plays the handover bar (one bar of overlap, the
! dovetail), silent bars are whole-bar rests keeping the
! bar's attributes, and unassigned bars rest everywhere.
:: dovetail-voice ( voice parts -- voices )
    voice parts dovetail-plan :> plan
    parts [| name index | voice plan index (part-voice) ]
    map-index ;

:: dovetail-summary ( voice parts -- summary )
    voice parts dovetail-plan :> plan
    plan [ dup [ parts nth ] [ drop "—" ] if ] map
    " → " join ;

! distribute-chord: assign chord pitches to parts (given
! low to high) greedily, lowest pitch first, each to the
! earliest still-free part whose range covers it. The
! result aligns with parts, f where a part rests.
! Pitches no part can take are left over; chord-complete?
! says whether the section covers the chord.
:: distribute-chord ( pitches parts -- assignment )
    parts length f <array> :> assignment
    pitches [ semi>> ] sort-by [| pitch |
        parts [| name index |
            index assignment nth not
            pitch name instrument-range pitch-in-range? and
            [ index ] [ f ] if
        ] map-index sift dup empty?
        [ drop ] [ first :> index
            pitch index assignment set-nth ] if
    ] each assignment ;

:: chord-complete? ( pitches assignment -- ? )
    assignment sift [ dup step>> swap semi>> 2array ] map :> covered
    pitches [ dup step>> swap semi>> 2array covered member? ]
    all? ;

<PRIVATE

:: (split-bar) ( b attack? -- bar' )
    f :> seen!
    b events>> [| event |
        event (event-pitches) empty? [ event ] [
            seen [ attack? ] [ attack? not ] if
            [ event event-duration { } rest-event boa ]
            [ event ] if
            t seen!
        ] if
    ] map b attributes>> bar boa ;

:: (split-voice) ( voice attack? -- voice' )
    voice bars>> [ attack? (split-bar) ] map
    voice stem>> voice-part boa ;

PRIVATE>

! attack-sustain: split a line into the layer that
! attacks (first pitched event of each bar, rests after)
! and the layer that sustains (the rest of each bar).
! The classic doubling where one part articulates and
! another holds. Ties crossing the split are not
! rewritten; check marks before engraving.
:: attack-sustain ( voice -- attack sustain )
    voice t (split-voice) voice f (split-voice) ;
