! Factor Music Words -- sounding projection.
!
! Projects the notation model to sounding events
! { onset-beats ratio beats }, exact rationals throughout.
! A percussion head sounds as { onset-beats instrument
! beats } with the instrument name string in place of
! the ratio; ties do not merge percussion hits.
! Ties merge (per chord head), tuplets scale real time, grace
! notes are excluded, repeats expand with their alternatives,
! rests (spacer rests included) advance the clock. A
! A transposing staff sounds at concert pitch: every
! written ratio is multiplied by the staff's transposition
! interval ratio (group declarations inherited), so the
! output is what a listener hears, not what the player
! reads. A bare voice/bar/event sequence has no staff and
! sounds as written.
! D.C./D.S. jump instruction expands through the model's
! performance plan: play to the instruction, jump back
! once, stop at Fine or jump to the coda at To Coda.
! Internal repeats are not re-taken on the jumped-back
! pass (a volta repeat plays body plus last ending);
! repeats in the coda section are taken. The plan is
! score-wide: signs declared in any voice govern every
! voice, which are assumed bar-aligned. Dynamics and
! articulations belong to an optional performance layer
! and are ignored here.
USING: accessors arrays assocs combinators kernel locals math
       music.notation.model sequences sorting vectors ;
IN: music.notation.sounding

<PRIVATE

! repeats? is f on the jumped-back pass of a D.C./D.S.,
! suppressing internal repeat-sections there.
TUPLE: walk-state onset results pending repeats? factor ;

:: <walk-state> ( factor -- state )
    0 V{ } clone H{ } clone t factor walk-state boa ;

! Record one sounding pitch. If a tie is pending for this ratio,
! extend that event instead of starting a new one; a tie mark
! (re)arms the pending entry.
:: (sound-pitch) ( state ratio beats tied? -- )
    ratio state pending>> at [
        :> index
        index state results>> nth :> event
        event third beats + 2 event set-nth
        ratio state pending>> delete-at
        tied? [ index ratio state pending>> set-at ] when
    ] [
        state onset>> ratio beats 3array
        state results>> push
        tied? [
            state results>> length 1 -
            ratio state pending>> set-at
        ] when
    ] if* ;

:: (beats) ( event scale -- beats )
    event duration>> 4 * scale * ;

DEFER: (walk-events)

:: (walk-event) ( state event scale -- )
    {
        { [ event grace-event? ] [ ] }
        { [ event cue-event? ]
          [ state dup onset>> event scale (beats) + >>onset drop ] }
        { [ event note-event? ]
          [ state event pitch>> ratio>> state factor>> *
            event scale (beats)
            event marks>> "tie" has-mark? (sound-pitch)
            state dup onset>> event scale (beats) + >>onset drop ] }
        { [ event chord-event? ]
          [ event heads>> [| head |
                head percussion-head? [
                    state onset>> head instrument>>
                    event scale (beats) 3array
                    state results>> push
                ] [
                    state head pitch>> ratio>> state factor>> *
                    event scale (beats)
                    head marks>> "tie" has-mark?
                    event marks>> "tie" has-mark? or (sound-pitch)
                ] if
            ] each
            state dup onset>> event scale (beats) + >>onset drop ] }
        { [ event rest-event? ]
          [ state dup onset>> event scale (beats) + >>onset drop ] }
        { [ event tuplet-group? ]
          [ state event events>> scale event scale>> *
            (walk-events) ] }
        { [ event repeat-section? ]
          [ state repeats?>> [
                event alternatives>> [| alt |
                    state event body>> alt append scale
                    (walk-events)
                ] each
            ] [
                state event body>>
                event alternatives>> dup empty?
                [ drop { } ] [ last ] if append
                scale (walk-events)
            ] if ] }
        [ ]
    } cond ;

:: (walk-events) ( state events scale -- )
    events [| event | state event scale (walk-event) ] each ;

: (events>sounding) ( events -- sounding )
    1 <walk-state> [ swap 1 (walk-events) ] keep
    results>> >array ;

! Walk one voice under a performance plan. A plan index
! past the voice's bars contributes nothing.
:: (voice-plan>sounding) ( voice plan factor -- sounding )
    factor <walk-state> :> state
    plan [| entry |
        entry first voice bars>> ?nth [
            state entry second >>repeats? drop
            state swap events>> 1 (walk-events)
        ] when*
    ] each
    state results>> >array ;

: (voice>sounding) ( voice -- sounding )
    dup voice-performance-plan 1 (voice-plan>sounding) ;

! { { voice factor } ... } for an item, the factor being
! the effective transposition ratio of the voice's home
! staff (1 for a concert staff).
DEFER: (item-voice-factors)

:: (item-voice-factors) ( item inherited -- pairs )
    item transposition>> inherited effective-transposition
    :> effective
    item staff-group? [
        item staves>>
        [ effective (item-voice-factors) ] map concat
    ] [
        item voices>> [
            effective [ ratio>> ] [ 1 ] if* 2array
        ] map
    ] if ;

:: (pairs>sounding) ( pairs -- sounding )
    pairs [ first ] map voices-performance-plan :> plan
    pairs [ first2 plan swap (voice-plan>sounding) ] map
    concat
    [ dup first swap second dup number?
      [ >float ] [ drop 0 ] if 2array ] sort-by ;

:: (voices>sounding) ( voices -- sounding )
    voices [ 1 2array ] map (pairs>sounding) ;

PRIVATE>

! >sounding renders a score, staff, voice, bar, or a sequence of
! events. Voices and staves merge, sorted by onset.
: >sounding ( x -- sounding )
    {
        { [ dup score? ]
          [ score-voice-transpositions
            [ first2 [ ratio>> ] [ 1 ] if* 2array ] map
            (pairs>sounding) ] }
        { [ dup staff-group? ]
          [ f (item-voice-factors) (pairs>sounding) ] }
        { [ dup staff? ]
          [ f (item-voice-factors) (pairs>sounding) ] }
        { [ dup voice-part? ] [ (voice>sounding) ] }
        { [ dup bar? ] [ events>> (events>sounding) ] }
        [ (events>sounding) ]
    } cond ;

! >phrase drops onsets for single-line music, giving the phrase
! model { ratio beats } of the core music vocabulary. Rests are
! not represented; use >sounding when they matter.
: >phrase ( x -- phrase )
    >sounding [ rest ] map ;
