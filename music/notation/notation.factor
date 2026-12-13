! Factor Music Words -- notation authoring DSL.
!
! CMN-style authoring: pitch words (music.notation.pitches) return
! pitches, modifier words promote them to events, and commas
! collect events inside a quotation:
!
!     [ c4 q tie , c4 q , d4 e. tenuto , e4 q , ] cmn
!
! cmn normalizes: bare pitches become notes, and events without an
! explicit duration inherit the most recent one (initially a
! quarter), scoped through nested groups. voice additionally folds
! barline markers into bars. See NOTATION-DESIGN.md.
USING: accessors arrays combinators kernel locals make math
       music.notation.model music.notation.tuning sequences ;
IN: music.notation

! --- collection ---

:: cmn-raw ( quot -- seq ) [ quot call( -- ) ] { } make ;

! --- promotion and modifiers ---
! Modifier words accept a pitch, note, chord, or rest and return
! an event, so order is free: c4 q tenuto and c4 tenuto q agree.

<PRIVATE

: >event ( event -- event' )
    dup pitch? [ f { } note-event boa ] [ clone ] if ;

:: (set-duration) ( event duration -- event' )
    event >event duration >>duration ;

:: (add-mark) ( event mark -- event' )
    event >event dup marks>> mark suffix >>marks ;

PRIVATE>

! Durations are fractions of a whole note.
: w ( event -- event' ) 1 (set-duration) ;
: h ( event -- event' ) 1/2 (set-duration) ;
: q ( event -- event' ) 1/4 (set-duration) ;
: e ( event -- event' ) 1/8 (set-duration) ;
: s ( event -- event' ) 1/16 (set-duration) ;
: w. ( event -- event' ) 3/2 (set-duration) ;
: h. ( event -- event' ) 3/4 (set-duration) ;
: q. ( event -- event' ) 3/8 (set-duration) ;
: e. ( event -- event' ) 3/16 (set-duration) ;
: s. ( event -- event' ) 3/32 (set-duration) ;

: r ( -- rest-event ) f { } rest-event boa ;

! spacer: an invisible rest. Duration modifiers and inheritance
! apply as for r. Put one after end-of-bar grace notes to repay
! the time they stole, so the bar is full and sounding onsets
! do not drift: ... g5 grace , a5 grace , spacer , barline ,
: spacer ( -- rest-event )
    f "spacer" <mark> 1array rest-event boa ;

! Articulations and expression marks.
: tenuto ( event -- event' ) "tenuto" <mark> (add-mark) ;
: staccato ( event -- event' ) "staccato" <mark> (add-mark) ;
: accent ( event -- event' ) "accent" <mark> (add-mark) ;
: marcato ( event -- event' ) "marcato" <mark> (add-mark) ;
: fermata ( event -- event' ) "fermata" <mark> (add-mark) ;
: tie ( event -- event' ) "tie" <mark> (add-mark) ;
: slur-start ( event -- event' ) "slur-start" <mark> (add-mark) ;
: slur-end ( event -- event' ) "slur-end" <mark> (add-mark) ;
: phrase-slur-start ( event -- event' )
    "phrase-slur-start" <mark> (add-mark) ;
: phrase-slur-end ( event -- event' )
    "phrase-slur-end" <mark> (add-mark) ;
: cresc-start ( event -- event' ) "cresc-start" <mark> (add-mark) ;
: cresc-end ( event -- event' ) "cresc-end" <mark> (add-mark) ;
: dim-start ( event -- event' ) "dim-start" <mark> (add-mark) ;
: dim-end ( event -- event' ) "dim-end" <mark> (add-mark) ;
: beam-start ( event -- event' ) "beam-start" <mark> (add-mark) ;
: beam-end ( event -- event' ) "beam-end" <mark> (add-mark) ;
: grace ( event -- event' ) "grace" <mark> (add-mark) ;
: acciaccatura ( event -- event' )
    "grace" "acciaccatura" <mark-value> (add-mark) ;
: appoggiatura ( event -- event' )
    "grace" "appoggiatura" <mark-value> (add-mark) ;
: forced-accidental ( event -- event' )
    "forced-accidental" <mark> (add-mark) ;
: cautionary-accidental ( event -- event' )
    "cautionary-accidental" <mark> (add-mark) ;

! Dynamics. f is the false literal, so forte/piano spell it out.
: pp ( event -- event' ) "pp" <mark> (add-mark) ;
: piano ( event -- event' ) "p" <mark> (add-mark) ;
: mp ( event -- event' ) "mp" <mark> (add-mark) ;
: mf ( event -- event' ) "mf" <mark> (add-mark) ;
: forte ( event -- event' ) "f" <mark> (add-mark) ;
: ff ( event -- event' ) "ff" <mark> (add-mark) ;

:: fingering ( event n -- event' )
    event "fingering" n <mark-value> (add-mark) ;

! Ottava spans. The model pitch is always the sounding pitch;
! engraving shifts the display: level 1 is 8va (written an
! octave lower), -1 is 8vb, 2 is 15ma. The event carrying
! ottava-end is outside the span. A second ottava-start inside
! an open span changes the level; each start still needs its
! own ottava-end (spans-valid? counts them).
:: ottava-start ( event n -- event' )
    event "ottava-start" n <mark-value> (add-mark) ;
: ottava-up ( event -- event' ) 1 ottava-start ;
: ottava-down ( event -- event' ) -1 ottava-start ;
: ottava-end ( event -- event' ) "ottava-end" <mark> (add-mark) ;

! --- containers ---

<PRIVATE

: >head ( item -- head )
    {
        { [ dup note-head? ] [ ] }
        { [ dup pitch? ] [ { } note-head boa ] }
        { [ dup note-event? ] [ [ pitch>> ] [ marks>> ] bi note-head boa ] }
    } cond ;

PRIVATE>

! chord: collect pitches (or tied/marked notes) into one event
! sharing a duration: [ c4 , e4 tie , g4 , ] cmn-raw chord q
: chord ( seq -- chord-event )
    [ >head ] map f { } chord-event boa ;

: triplet ( seq -- tuplet-group ) 2/3 "3/2" tuplet-group boa ;
: quintuplet ( seq -- tuplet-group ) 4/5 "5/4" tuplet-group boa ;
: tuplet ( seq scale label -- tuplet-group ) tuplet-group boa ;

! repeat-volta takes three quotations: body, first ending,
! second ending.
:: repeat-volta ( body alt1 alt2 -- repeat-section )
    body cmn-raw
    alt1 cmn-raw alt2 cmn-raw 2array
    repeat-section boa ;

:: repeat-twice ( body -- repeat-section )
    body cmn-raw { { } { } } repeat-section boa ;

: barline ( -- barline-marker ) barline-marker new ;

! --- normalization ---
! Duration inheritance: an event with no explicit duration takes
! the most recent explicit one. Nested groups inherit at entry;
! changes inside do not leak out. Barlines do not reset.

<PRIVATE

DEFER: (normalize-events)

:: (normalize-event) ( event inherited -- event' inherited' )
    {
        { [ event pitch? ]
          [ event inherited { } note-event boa inherited ] }
        { [ event note-event? event chord-event? or
            event rest-event? or ]
          [ event duration>> [
                event clone event duration>>
            ] [
                event clone inherited >>duration inherited
            ] if ] }
        { [ event tuplet-group? ]
          [ event clone
            event events>> inherited (normalize-events) drop
            >>events inherited ] }
        { [ event repeat-section? ]
          [ event clone
            event body>> inherited (normalize-events) drop >>body
            dup alternatives>>
            [ inherited (normalize-events) drop ] map >>alternatives
            inherited ] }
        [ event inherited ]
    } cond ;

:: (normalize-step) ( state event -- state' )
    state first2 :> inherited :> done
    event inherited (normalize-event) :> next :> event'
    done event' suffix next 2array ;

:: (normalize-events) ( events inherited -- events' inherited' )
    events { } inherited 2array [ (normalize-step) ] reduce first2 ;

PRIVATE>

: normalize ( events -- events' )
    1/4 (normalize-events) drop ;

: cmn ( quot: ( -- ) -- events ) cmn-raw normalize ; inline

! --- bars, voices, staves, scores ---

<PRIVATE

:: (fold-step) ( state event -- state' )
    state first2 :> bars :> current
    event barline-marker? [
        { } bars current f bar boa suffix 2array
    ] [
        current event suffix bars 2array
    ] if ;

:: (finish-bars) ( state -- bars )
    state first2 :> bars :> current
    current empty? bars empty? not and
    [ bars ] [ bars current f bar boa suffix ] if ;

PRIVATE>

: fold-bars ( events -- bars )
    { { } { } } [ (fold-step) ] reduce (finish-bars) ;

: voice ( quot: ( -- ) -- voice-part )
    cmn fold-bars f voice-part boa ; inline

: stem-up ( voice -- voice' ) clone "up" >>stem ;
: stem-down ( voice -- voice' ) clone "down" >>stem ;

: make-staff ( clef voices -- staff ) staff boa ;
: treble-staff ( voices -- staff ) "treble" swap make-staff ;
: bass-staff ( voices -- staff ) "bass" swap make-staff ;

! Staff groups engrave as one unit. piano-staff is the grand
! staff: \new PianoStaff << treble bass >>. A score's staves
! sequence may mix staff and staff-group values.
: make-staff-group ( kind staves -- staff-group )
    staff-group boa ;
: piano-staff ( staves -- staff-group )
    "PianoStaff" swap make-staff-group ;

! A score with defaults: C major, triadic tuning, A4 = 440,
! 4/4, no pickup. Adjust with the score slot writers (>>tonic,
! >>mode, >>tuning-name, >>reference, >>time, >>partial).
:: <score> ( staves -- score )
    28 0 spelled "major" "triadic" 440 { 4 4 } f staves score boa ;

! pickup declares an anacrusis: the first bar lasts duration
! (a fraction of a whole note, e.g. 1/4) instead of a full bar.
:: pickup ( score duration -- score' )
    score clone duration >>partial ;
