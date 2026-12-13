! Factor Music Words -- sounding projection.
!
! Projects the notation model to sounding events
! { onset-beats ratio beats }, exact rationals throughout.
! Ties merge (per chord head), tuplets scale real time, grace
! notes are excluded, repeats expand with their alternatives,
! rests (spacer rests included) advance the clock. Dynamics and articulations belong to
! an optional performance layer and are ignored here.
USING: accessors arrays assocs combinators kernel locals math
       music.notation.model sequences sorting vectors ;
IN: music.notation.sounding

<PRIVATE

TUPLE: walk-state onset results pending ;

: <walk-state> ( -- state )
    0 V{ } clone H{ } clone walk-state boa ;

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
        { [ event note-event? ]
          [ state event pitch>> ratio>>
            event scale (beats)
            event marks>> "tie" has-mark? (sound-pitch)
            state dup onset>> event scale (beats) + >>onset drop ] }
        { [ event chord-event? ]
          [ event heads>> [| head |
                state head pitch>> ratio>>
                event scale (beats)
                head marks>> "tie" has-mark?
                event marks>> "tie" has-mark? or (sound-pitch)
            ] each
            state dup onset>> event scale (beats) + >>onset drop ] }
        { [ event rest-event? ]
          [ state dup onset>> event scale (beats) + >>onset drop ] }
        { [ event tuplet-group? ]
          [ state event events>> scale event scale>> *
            (walk-events) ] }
        { [ event repeat-section? ]
          [ event alternatives>> [| alt |
                state event body>> alt append scale (walk-events)
            ] each ] }
        [ ]
    } cond ;

:: (walk-events) ( state events scale -- )
    events [| event | state event scale (walk-event) ] each ;

: (events>sounding) ( events -- sounding )
    <walk-state> [ swap 1 (walk-events) ] keep
    results>> >array ;

: (voice>sounding) ( voice -- sounding )
    voice-events (events>sounding) ;

PRIVATE>

! >sounding renders a score, staff, voice, bar, or a sequence of
! events. Voices and staves merge, sorted by onset.
: >sounding ( x -- sounding )
    {
        { [ dup score? ]
          [ staves>> [ >sounding ] map concat sort ] }
        { [ dup staff-group? ]
          [ staves>> [ >sounding ] map concat sort ] }
        { [ dup staff? ]
          [ voices>> [ (voice>sounding) ] map concat sort ] }
        { [ dup voice-part? ] [ (voice>sounding) ] }
        { [ dup bar? ] [ events>> (events>sounding) ] }
        [ (events>sounding) ]
    } cond ;

! >phrase drops onsets for single-line music, giving the phrase
! model { ratio beats } of the core music vocabulary. Rests are
! not represented; use >sounding when they matter.
: >phrase ( x -- phrase )
    >sounding [ rest ] map ;
