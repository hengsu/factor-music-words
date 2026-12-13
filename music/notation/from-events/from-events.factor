! Factor Music Words -- event bars to notation model.
!
! The reverse projection: sounding event data (bars of
! { start midi dur } in ticks, rests as gaps) back into the
! notation model. This direction is not unique -- spelling,
! voice assignment, tie splitting and ornament reading must be
! inferred -- so the inference rules are explicit here:
!
! * Spelling comes from a caller-supplied quotation
!   ( midi bar-index -- letter alter ), letter 0..6 for c..b.
!   The ratio is then resolved by music.notation.tuning under
!   the config tonic, so enharmonic spellings keep distinct
!   just-intonation ratios.
! * The grid is a 32nd note (ticks-per-quarter / 8). Events
!   shorter than the grid are grace-note realizations: they
!   become grace notes attached to the next main onset, in
!   that onset's voice, and are excluded from sounding.
! * A main event whose end falls off the grid (time stolen by
!   a following grace realization) is snapped up to the grid.
! * Simultaneous events with the same start and end form a
!   chord. Overlapping lines are separated into voices by
!   greedy lane assignment (a lane is free when its last group
!   has ended; the lowest-numbered free lane wins, so the main
!   line returns to voice 1 after an overlap).
!   Voice 1 stems up, later voices stem down, and their gaps
!   are spacer rests so printed rests do not collide.
! * Notes crossing barlines, and lengths that are not a
!   standard value, are split into tied standard values.
!   Gaps become rests of standard values.
USING: accessors arrays assocs combinators kernel locals math
       math.order music.notation.model music.notation.tuning
       namespaces sequences sorting vectors ;
IN: music.notation.from-events

! spelling is a quotation ( midi bar-index -- letter alter );
! tonic is a pitch whose ratio anchors the tuning table, or f
! to keep the ambient tuning context.
TUPLE: event-config ticks-per-quarter bar-ticks pickup-ticks
       spelling tonic ;

! Defaults: 384 ticks per quarter, 2/4 bars, 1-beat pickup.
! Adjust with the slot writers.
:: <event-config> ( spelling tonic -- config )
    384 768 384 spelling tonic event-config boa ;

! Default spelling: sharps, except B flat. Pieces with flat
! key areas supply their own quotation.
CONSTANT: sharp-spellings
    { { 0 0 } { 0 1 } { 1 0 } { 1 1 } { 2 0 } { 3 0 }
      { 3 1 } { 4 0 } { 4 1 } { 5 0 } { 6 -1 } { 6 0 } }

: sharp-spelling ( midi bar -- letter alter )
    drop 12 mod sharp-spellings nth first2 ;

<PRIVATE

TUPLE: raw-event start midi end bar ;
TUPLE: note-group start end midis bar lane ;

:: grid ( config -- ticks ) config ticks-per-quarter>> 8 /i ;

:: bar-start ( config index -- ticks )
    index zero? [ 0 ]
    [ config pickup-ticks>> index 1 - config bar-ticks>> * + ] if ;

:: bar-length ( config index -- ticks )
    index zero? config pickup-ticks>> config bar-ticks>> ? ;

:: snap-end ( config end -- end' )
    end config grid + 1 - config grid /i config grid * ;

! Flatten bars to absolute raw events, split into main events
! (end snapped to the grid) and grace realizations.
:: flatten-bars ( bars config -- main graces )
    V{ } clone :> main V{ } clone :> graces
    bars [| bar-events index |
        config index bar-start :> offset
        bar-events [| event |
            event first3 :> dur :> midi :> start
            offset start + midi
            offset start dur + + index raw-event boa :> raw
            dur config grid < [ raw graces push ] [
                raw clone config raw end>> snap-end >>end
                main push
            ] if
        ] each
    ] each-index
    main graces ;

! Group simultaneous equal-length main events into chords.
:: group-events ( main -- groups )
    H{ } clone :> table
    main [| raw |
        raw start>> raw end>> 2array :> key
        key table at [
            raw midi>> swap midis>> push
        ] [
            raw start>> raw end>> raw midi>> 1array >vector
            raw bar>> f note-group boa key table set-at
        ] if*
    ] each
    table values
    [ [ start>> ] [ end>> neg ] bi 2array ] sort-by ;

:: group-mean ( group -- mean )
    group midis>> dup sum swap length / ;

! Greedy lane assignment. Lanes are { end mean } pairs in a
! vector; a group takes the lowest-numbered free lane, or
! opens a new lane.
:: assign-lanes ( groups -- nlanes )
    V{ } clone :> lanes
    groups [| group |
        lanes [ first group start>> <= ] filter
        dup empty? [
            drop group lanes length >>lane drop
            group end>> group group-mean 2array lanes push
        ] [
            first lanes index :> lane
            group lane >>lane drop
            group end>> group group-mean 2array
            lane lanes set-nth
        ] if
    ] each
    lanes length ;

! Grace realizations attach to the next main onset, in the
! lane of the highest group at that onset. Returns an assoc
! { lane onset } -> grace raw-events in start order.
:: attach-graces ( graces groups -- table )
    H{ } clone :> table
    graces [ start>> ] sort-by [| grace |
        groups [ start>> grace start>> > ] filter
        dup empty? [ "grace note with no following note" throw ] when
        [ start>> ] sort-by :> following
        following first start>> :> onset
        following [ start>> onset = ] filter
        [ group-mean ] sort-by last lane>> :> lane
        lane onset 2array :> key
        key table at [ grace swap push ]
        [ grace 1array >vector key table set-at ] if*
    ] each
    table ;

! --- building notation events ---

:: midi>pitch ( config midi bar -- pitch )
    midi bar config spelling>> call( midi bar -- letter alter )
    :> alter :> letter
    midi alter - letter natural-semis nth - 12 /i 1 - :> octave
    octave 7 * letter + midi 60 - spelled ;

! Standard lengths in ticks, longest first: whole, dotted
! half, half, dotted quarter, quarter, dotted eighth,
! eighth, dotted 16th, 16th, dotted 32nd, 32nd (scaled by
! ticks-per-quarter). Segments are clipped to their bar, so
! a whole note only appears in a bar at least that long.
:: standard-lengths ( config -- lengths )
    { 4 3 2 3/2 1 3/4 1/2 3/8 1/4 3/16 1/8 }
    [ config ticks-per-quarter>> * ] map ;

:: decompose ( config ticks -- pieces )
    ticks 0 <= [ { } ] [
        config standard-lengths [ ticks <= ] find nip :> piece
        piece config ticks piece - decompose swap prefix
    ] if ;

:: ticks>duration ( config ticks -- duration )
    ticks config ticks-per-quarter>> 4 * / ;

:: tie-marks ( tied? -- marks )
    tied? [ "tie" <mark> 1array ] [ { } ] if ;

:: note-pieces ( config group ticks tied-after? -- events )
    config ticks decompose :> pieces
    pieces [| piece index |
        index pieces length 1 - < tied-after? or :> tied?
        group midis>> length 1 = [
            config group midis>> first group bar>> midi>pitch
            config piece ticks>duration tied? tie-marks
            note-event boa
        ] [
            group midis>> [| midi |
                config midi group bar>> midi>pitch
                tied? tie-marks note-head boa
            ] map config piece ticks>duration { } chord-event boa
        ] if
    ] map-index ;

:: rest-pieces ( config ticks spacer? -- events )
    config ticks decompose [
        config swap ticks>duration
        spacer? [ "spacer" <mark> 1array ] [ { } ] if
        rest-event boa
    ] map ;

:: grace-events ( config graces bar -- events )
    graces [| grace |
        config grace midi>> bar midi>pitch 1/16
        "grace" <mark> 1array note-event boa
    ] map ;

! One lane's bar: segments of its groups clipped to the bar,
! rests in the gaps, grace notes before their target segment.
:: lane-bar ( config groups grace-table lane index -- bar )
    config index bar-start :> start
    start config index bar-length + :> end
    V{ } clone :> events
    start :> cursor!
    groups [ lane>> lane = ] filter
    [ end>> start > ] filter [ start>> end < ] filter
    [| group |
        group start>> start max :> seg-start
        group end>> end min :> seg-end
        seg-start cursor > [
            config seg-start cursor - lane 0 > rest-pieces
            events push-all
        ] when
        group start>> seg-start = [
            lane seg-start 2array grace-table at [
                config swap index grace-events events push-all
            ] when*
        ] when
        config group seg-end seg-start -
        seg-end group end>> < note-pieces events push-all
        seg-end cursor!
    ] each
    end cursor > [
        config end cursor - lane 0 > rest-pieces events push-all
    ] when
    events f bar boa ;

:: lane-voice ( config bars groups grace-table lane nlanes
                -- voice )
    bars length <iota>
    [| index | config groups grace-table lane index lane-bar ] map
    nlanes 1 > [ lane zero? "up" "down" ? ] [ f ] if
    voice-part boa ;

PRIVATE>

! event-bars>voices converts bars of { start midi dur } tick
! events (start relative to the bar) into notation voices for
! one staff, following the inference rules in the header.
:: event-bars>voices ( bars config -- voices )
    bars config flatten-bars :> graces :> main
    main group-events :> groups
    groups assign-lanes :> nlanes
    graces groups attach-graces :> grace-table
    config tonic>> current-tonic get or
    [
        nlanes <iota>
        [| lane | config bars groups grace-table lane nlanes
          lane-voice ] map
    ] with-tonic ;
