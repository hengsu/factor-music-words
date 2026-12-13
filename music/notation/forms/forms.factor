! Factor Music Words -- notation-level form formatters.
!
! The music.forms formatters lifted from phrases to notation:
! these operate on voice-part values (bars of events) and preserve
! spelling, marks, and bar structure, so the result still engraves
! through music.notation.lilypond and sounds through
! music.notation.sounding. Retrograde, augmentation, and inversion
! are deliberately absent: at notation level they need
! re-notation (duration rewriting, tie re-splitting, re-barring),
! so they stay sounding-level operations (NOTATION-DESIGN.md s.9).
!
! Naming: formatters carry the -notation suffix so this vocabulary
! can be imported together with music.forms without collisions.
! The building blocks (seq-voices, transpose-voice, delay-voice,
! voice-total-beats) need no suffix.
USING: accessors arrays combinators kernel locals math
       math.functions math.order music.notation.model
       music.notation.tuning sequences ;
IN: music.notation.forms

! --- measuring ---

<PRIVATE

! Real time in beats, repeats expanded: each alternative plays
! the body once more. Grace notes count 0, tuplets scale.
DEFER: (event-beats)

: (events-beats) ( events -- beats ) [ (event-beats) ] map sum ;

:: (event-beats) ( event -- beats )
    {
        { [ event grace-event? ] [ 0 ] }
        { [ event tuplet-group? ]
          [ event events>> (events-beats) event scale>> * ] }
        { [ event repeat-section? ]
          [ event body>> (events-beats) :> body
            event alternatives>>
            [ (events-beats) body + ] map sum ] }
        { [ event note-event? event chord-event? or
            event rest-event? or ]
          [ event duration>> 4 * ] }
        [ 0 ]
    } cond ;

PRIVATE>

: voice-total-beats ( voice -- beats )
    bars>> [ events>> (events-beats) ] map sum ;

! --- sequencing ---

! voice-append concatenates bar sequences; the stem direction of
! the first voice wins.
:: voice-append ( v1 v2 -- voice )
    v1 bars>> v2 bars>> append v1 stem>> voice-part boa ;

: seq-voices ( voices -- voice )
    dup empty? [ drop { } f voice-part boa ]
    [ unclip [ voice-append ] reduce ] if ;

<PRIVATE

:: (rep-voice) ( voice n -- voice' )
    n [ voice ] replicate seq-voices ;

PRIVATE>

! --- transposition ---

<PRIVATE

DEFER: (map-event-pitches)

:: (map-events) ( events quot -- events' )
    events [ quot (map-event-pitches) ] map ;

! Rebuild an event with every pitch mapped by quot, recursing
! into chords, tuplets, and repeats. Nothing is mutated: tuples
! are cloned and pitches replaced, so the original voice and
! everything shared with it stay intact.
:: (map-event-pitches) ( event quot -- event' )
    {
        { [ event note-event? ]
          [ event clone event pitch>> quot call( p -- p' ) >>pitch ] }
        { [ event chord-event? ]
          [ event clone event heads>> [
                clone dup pitch>> quot call( p -- p' ) >>pitch
            ] map >>heads ] }
        { [ event tuplet-group? ]
          [ event clone event events>> quot (map-events) >>events ] }
        { [ event repeat-section? ]
          [ event clone
            event body>> quot (map-events) >>body
            dup alternatives>>
            [ quot (map-events) ] map >>alternatives ] }
        [ event clone ]
    } cond ;

:: (map-voice-pitches) ( voice quot -- voice' )
    voice bars>> [
        clone dup events>> quot (map-events) >>events
    ] map voice stem>> voice-part boa ;

! Diatonic shift of one pitch: step moves by dstep, the alter
! (chromatic quality) travels with it, and the ratio is
! re-resolved from the tuning table at the new spelling, scaled
! by the pitch's deviation from the table -- the same deviation
! preservation sharp/flat use, so an explicit comma-up survives
! the shift instead of being silently normalised away.
:: (diatonic-shift) ( p dstep -- pitch' )
    p step>> dstep + :> step'
    step' natural-semi p pitch-alter + :> semi'
    step' semi' spelled :> resolved
    p ratio>> p step>> p semi>> spelled ratio>> / :> deviation
    step' semi' resolved ratio>> deviation * pitch boa ;

PRIVATE>

! transpose-voice: strict transposition by an interval triple.
! Spelling and ratio move together, so a fifth above B is F#.
:: transpose-voice ( voice interval -- voice' )
    voice [ interval transpose ] (map-voice-pitches) ;

! diatonic-transpose-voice: tonal transposition. The step shifts
! and the ratio is re-resolved in the current tuning context, so
! a fourth of steps above B (in C) is F natural, staying in key.
! Comma deviation from the table is preserved (see above).
:: diatonic-transpose-voice ( voice dstep -- voice' )
    voice [ dstep (diatonic-shift) ] (map-voice-pitches) ;

! --- delay ---

<PRIVATE

CONSTANT: rest-values { 1 1/2 1/4 1/8 1/16 1/32 1/64 }

! Greedy binary decomposition of a whole-note fraction into
! standard rest values. Anything not a multiple of a 64th
! (1/16 beat) is rejected rather than approximated.
:: (rest-durations) ( fraction -- durations )
    fraction zero? [ { } ] [
        rest-values [ fraction <= ] find nip [
            :> value
            fraction value - (rest-durations) value prefix
        ] [ "delay is not a multiple of 1/16 beat" throw ] if*
    ] if ;

! Split a whole-note fraction into leading bars of at most a
! whole note each. The rests are spacers: printed rests from
! several delayed voices collide (LilyPond warns), spacers
! occupy the same time invisibly.
:: (delay-bars) ( fraction -- bars )
    fraction zero? [ { } ] [
        fraction 1 min :> chunk
        chunk (rest-durations)
        [ "spacer" <mark> 1array rest-event boa ] map f bar boa
        fraction chunk - (delay-bars) swap prefix
    ] if ;

PRIVATE>

! delay-voice prepends spacer rests totalling beats (quarter-note beats)
! as their own leading bars (at most a whole note per bar),
! leaving the theme's bars untouched. Barlines between canon
! voices then show the entry offset explicitly instead of
! merging rests into the first theme bar.
:: delay-voice ( voice beats -- voice' )
    beats zero? [ voice ] [
        beats 4 / (delay-bars)
        voice bars>> append voice stem>> voice-part boa
    ] if ;

! --- canon ---

<PRIVATE

: (interval^) ( interval k -- interval' )
    swap <array> 0 0 1 interval boa [ music.notation.model:compose ] reduce ;

:: (canon-voice) ( theme delay interval k -- voice )
    theme interval k (interval^) transpose-voice
    delay k * delay-voice ;

:: (canon-diatonic-voice) ( theme delay dstep k -- voice )
    theme dstep k * diatonic-transpose-voice
    delay k * delay-voice ;

PRIVATE>

! canon-notation: voice k is the theme strict-transposed by
! interval composed k times and delayed by k * delay beats.
! The identity interval 0 0 1 gives a round.
:: canon-notation ( theme delay interval n -- voices )
    n <iota> [ [ theme delay interval ] dip (canon-voice) ] map ;

! canon-diatonic: the tonal counterpart; voice k is shifted by
! k * dstep steps with ratios re-resolved in the tuning context.
:: canon-diatonic ( theme delay dstep n -- voices )
    n <iota> [ [ theme delay dstep ] dip
               (canon-diatonic-voice) ] map ;

! --- sectional forms ---

! rondo-notation: refrain, then each episode followed by the
! refrain. { B C } gives ABACA; { B C B } gives ABACABA.
:: rondo-notation ( refrain episodes -- voice )
    episodes empty? [ refrain ]
    [ { refrain episodes first
        refrain episodes rest rondo-notation } seq-voices ] if ;

:: ternary-notation ( a b -- voice ) { a b a } seq-voices ;

: binary-notation ( a b -- voice )
    [ 2 (rep-voice) ] bi@ 2array seq-voices ;

! variations-notation: the theme, then the theme transformed by
! each quotation (voice -- voice) in turn.
:: variations-notation ( theme quots -- voice )
    theme 1array quots [ theme swap call( v -- v' ) ] map
    append seq-voices ;

! ostinato-notation: the bass repeated enough times to cover the
! melody's total beats (repeats expanded, tuplets scaled), the
! two returned as voices { bass' melody }.
:: ostinato-notation ( bass melody -- voices )
    bass voice-total-beats dup zero?
    [ drop "ostinato bass has zero duration" throw ] when
    melody voice-total-beats swap / ceiling >integer
    bass swap (rep-voice) melody 2array ;

! steps-notation: a sequence -- the voice repeated n times, the
! k-th repetition strict-transposed by interval composed k times.
:: steps-notation ( voice interval n -- voice' )
    n <iota> [| k | voice interval k (interval^) transpose-voice ]
    map seq-voices ;

! steps-diatonic-notation: the tonal sequence, shifted by
! k * dstep steps at the k-th repetition.
:: steps-diatonic-notation ( voice dstep n -- voice' )
    n <iota> [| k | voice dstep k * diatonic-transpose-voice ]
    map seq-voices ;
