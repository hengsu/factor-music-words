! Factor Music Words -- notation model.
!
! The canonical score model for the music.notation DSL (see
! NOTATION-DESIGN.md). Authoring quotations execute into these
! tuples; the LilyPond and sounding vocabularies are projections
! out of them. Nothing here knows about a rendering target.
!
! Pitch is a triple { step, semi, ratio }: step is the diatonic
! index (C4 = 28, seven steps per octave), semi the chromatic
! position relative to C4 = 0, and ratio the exact just-intonation
! frequency ratio relative to C4 = 1. Spelling (step/semi) drives
! engraving, ratio drives sounding. Interval is the same triple
! read as a difference; pitches form an affine space over the
! interval group Z x Z x Q>0.
USING: accessors arrays assocs combinators kernel locals math
       math.functions sequences strings ;
IN: music.notation.model

TUPLE: pitch step semi ratio ;
TUPLE: interval dstep dsemi ratio ;
TUPLE: mark kind value placement ;
TUPLE: note-head pitch marks ;
TUPLE: note-event pitch duration marks ;
TUPLE: chord-event heads duration marks ;
TUPLE: rest-event duration marks ;
TUPLE: tuplet-group events scale label ;
TUPLE: repeat-section body alternatives ;
TUPLE: barline-marker ;
! A key signature: tonic spelling (a pitch; only letter and
! alter matter) plus mode name. The score tuple carries the
! initial one as its tonic/mode slots; a mid-score change is
! stored in the attributes of the bar where it takes effect,
! under the "key" key. Engraving and accidental display follow
! it from that bar on. It is not a tonic shift: pitches already
! resolved keep their ratios (NOTATION-DESIGN.md s.3-4).
TUPLE: key-signature tonic mode ;
! Authoring marker, folded into bar attributes by voice
! normalization, like barline-marker folds into bars.
TUPLE: key-change-marker tonic mode ;
TUPLE: bar events attributes ;
TUPLE: voice-part bars stem ;
TUPLE: staff clef voices ;
! A staff-group bundles staves that engrave as one unit, e.g.
! kind "PianoStaff" for a piano grand staff. A score's staves
! sequence may mix staff and staff-group values.
TUPLE: staff-group kind staves ;
! partial is the pickup (anacrusis) duration as a fraction of a
! whole note, or f for none; the first bar is then that long.
TUPLE: score tonic mode tuning-name reference time partial staves ;

! --- pitch spelling ---

CONSTANT: natural-semis { 0 2 4 5 7 9 11 }
CONSTANT: letter-names "cdefgab"

! Factor's mod truncates toward zero; degree arithmetic needs
! floored modulo so negative differences wrap into 0..y-1.
:: floored-mod ( x y -- n ) x y mod dup 0 < [ y + ] when ;

! natural-semi: chromatic position of a diatonic step with no
! accidental. C4 (step 28) is 0.
:: step-octave ( step -- n )
    step step 7 floored-mod - 7 /i ;

:: natural-semi ( step -- semi )
    step step-octave 4 - 12 *
    step 7 floored-mod natural-semis nth + ;

: pitch-alter ( pitch -- alter )
    dup semi>> swap step>> natural-semi - ;

: pitch-letter ( pitch -- string )
    step>> 7 floored-mod letter-names nth 1string ;

: pitch-octave ( pitch -- n ) step>> step-octave ;

! --- key signatures ---

CONSTANT: letter-fifths { 0 2 4 -1 1 3 5 }
CONSTANT: mode-fifths-offsets
    H{ { "major" 0 } { "ionian" 0 } { "lydian" 1 }
       { "mixolydian" -1 } { "dorian" -2 } { "minor" -3 }
       { "aeolian" -3 } { "phrygian" -4 } { "locrian" -5 } }

! Fifths count of a key signature: sharps positive, flats
! negative. A major is 3, A minor is 0, F major is -1.
:: key-fifths ( key -- n )
    key mode>> mode-fifths-offsets at [
        key tonic>> step>> 7 floored-mod letter-fifths nth
        key tonic>> pitch-alter 7 * + +
    ] [ "unknown mode" throw ] if* ;

! Same signature, spelling-wise: tonic letter and alter and
! mode. Octave and ratio of the tonic pitch do not matter.
:: key=? ( key1 key2 -- ? )
    key1 tonic>> pitch-letter key2 tonic>> pitch-letter =
    key1 tonic>> pitch-alter key2 tonic>> pitch-alter = and
    key1 mode>> key2 mode>> = and ;

: score-key ( score -- key )
    [ tonic>> ] [ mode>> ] bi key-signature boa ;

! The key change taking effect at this bar, or f.
: bar-key ( bar -- key/f )
    attributes>> dup [ "key" swap at ] when ;

:: bar-with-key ( bar key -- bar' )
    bar clone
    bar attributes>> [ clone ] [ H{ } clone ] if*
    dup key "key" rot set-at >>attributes ;

! --- interval algebra ---
! transpose/compose/pitch-interval are componentwise
! add/add/multiply (or subtract/subtract/divide).

:: transpose ( p iv -- pitch' )
    p step>> iv dstep>> +
    p semi>> iv dsemi>> +
    p ratio>> iv ratio>> * pitch boa ;

:: compose ( iv1 iv2 -- interval' )
    iv1 dstep>> iv2 dstep>> +
    iv1 dsemi>> iv2 dsemi>> +
    iv1 ratio>> iv2 ratio>> * interval boa ;

:: pitch-interval ( p1 p2 -- interval )
    p1 step>> p2 step>> -
    p1 semi>> p2 semi>> -
    p1 ratio>> p2 ratio>> / interval boa ;

: negate-interval ( interval -- interval' )
    [ dstep>> neg ] [ dsemi>> neg ] [ ratio>> recip ] tri
    interval boa ;

! respell-up: the enharmonic respelling interval { 1, 0, 1 }.
: respell-up ( -- interval ) 1 0 1 interval boa ;
: respell-down ( -- interval ) -1 0 1 interval boa ;

! Named intervals. The name fixes step and semi; the ratio names
! the just-intonation variant (a major tone may be 9/8 or 10/9).
: octave-interval ( -- interval ) 7 12 2 interval boa ;
: fifth-interval ( -- interval ) 4 7 3/2 interval boa ;
: fourth-interval ( -- interval ) 3 5 4/3 interval boa ;
: major-third-interval ( -- interval ) 2 4 5/4 interval boa ;
: minor-third-interval ( -- interval ) 2 3 6/5 interval boa ;
: major-tone-interval ( -- interval ) 1 2 9/8 interval boa ;
: minor-tone-interval ( -- interval ) 1 2 10/9 interval boa ;
: syntonic-comma-interval ( -- interval ) 0 0 81/80 interval boa ;

! --- cents ---

: ratio-cents ( ratio -- cents )
    >float log 2 log / 1200 * ;

! Deviation of the exact ratio from the 12-TET pitch the spelling
! names. Over about 50 cents suggests spelling/ratio mismatch.
:: pitch-cents-deviation ( p -- cents )
    p ratio>> ratio-cents p semi>> 100 * - ;

! --- marks ---

: <mark> ( kind -- mark ) f f mark boa ;
: <mark-value> ( kind value -- mark ) f mark boa ;

: mark-kind? ( mark kind -- ? ) swap kind>> = ;

: has-mark? ( marks kind -- ? )
    [ mark-kind? ] curry any? ;

: find-mark ( marks kind -- mark/f )
    [ mark-kind? ] curry find nip ;

<PRIVATE

: event-marks ( event -- marks )
    {
        { [ dup note-event? ] [ marks>> ] }
        { [ dup rest-event? ] [ marks>> ] }
        { [ dup chord-event? ]
          [ [ marks>> ] [ heads>> [ marks>> ] map concat ] bi append ] }
        { [ dup tuplet-group? ] [ events>> [ event-marks ] map concat ] }
        { [ dup repeat-section? ]
          [ [ body>> ] [ alternatives>> concat ] bi append
            [ event-marks ] map concat ] }
        { [ dup bar? ] [ events>> [ event-marks ] map concat ] }
        [ drop { } ]
    } cond ;

PRIVATE>

: events-marks ( events -- marks ) [ event-marks ] map concat ;

! Span marks are validated by per-kind open counts, not a single
! stack: a slur and a hairpin normally cross. A dynamic mark
! closes an open hairpin.
CONSTANT: dynamic-kinds { "pp" "p" "mp" "mf" "f" "ff" "sfz" }
CONSTANT: span-kinds
    H{ { "slur-start" "slur" } { "slur-end" "slur" }
       { "phrase-slur-start" "phrase-slur" }
       { "phrase-slur-end" "phrase-slur" }
       { "cresc-start" "cresc" } { "cresc-end" "cresc" }
       { "dim-start" "dim" } { "dim-end" "dim" }
       { "beam-start" "beam" } { "beam-end" "beam" }
       { "pedal-start" "pedal" } { "pedal-end" "pedal" }
       { "ottava-start" "ottava" } { "ottava-end" "ottava" } }

<PRIVATE

: start-mark? ( kind -- ? ) "-start" tail? ;

:: (span-step) ( counts mark -- counts' ok? )
    mark kind>> :> kind
    kind dynamic-kinds member? [
        0 "cresc" counts set-at 0 "dim" counts set-at
        counts t
    ] [
        kind span-kinds at [
            kind span-kinds at counts at 0 or :> n
            kind start-mark? [
                n 1 + kind span-kinds at counts set-at counts t
            ] [
                n 0 > [
                    n 1 - kind span-kinds at counts set-at counts t
                ] [ counts f ] if
            ] if
        ] [ counts t ] if
    ] if ;

:: (spans-valid?) ( marks counts -- ? )
    marks empty? [ counts values [ 0 = ] all? ] [
        counts marks first (span-step)
        [ marks rest swap (spans-valid?) ] [ drop f ] if
    ] if ;

PRIVATE>

: spans-valid? ( events -- ? )
    events-marks H{ } clone (spans-valid?) ;

! --- durations ---
! Notated duration is a fraction of a whole note (quarter = 1/4).
! event-duration is real time in the same unit: tuplet scaling
! applied, grace notes count 0.

: grace-event? ( event -- ? )
    dup note-event? [ marks>> "grace" has-mark? ] [ drop f ] if ;

! A spacer rest occupies time but prints nothing (LilyPond s).
! It closes a bar that grace notes stole time from, and stands
! in for rests in delayed voices where printed rests collide.
: spacer-event? ( event -- ? )
    dup rest-event? [ marks>> "spacer" has-mark? ] [ drop f ] if ;

: event-duration ( event -- duration )
    {
        { [ dup grace-event? ] [ drop 0 ] }
        { [ dup note-event? ] [ duration>> ] }
        { [ dup chord-event? ] [ duration>> ] }
        { [ dup rest-event? ] [ duration>> ] }
        { [ dup tuplet-group? ]
          [ [ events>> [ event-duration ] map sum ] [ scale>> ] bi * ] }
        { [ dup repeat-section? ]
          [ [ body>> [ event-duration ] map sum ]
            [ alternatives>> first [ event-duration ] map sum ] bi + ] }
        [ drop 0 ]
    } cond ;

: bar-total ( bar -- duration )
    events>> [ event-duration ] map sum ;

: voice-bar-totals ( voice -- totals )
    bars>> [ bar-total ] map ;

! All events of a voice as one flat sequence (bars concatenated).
: voice-events ( voice -- events )
    bars>> [ events>> ] map concat ;
