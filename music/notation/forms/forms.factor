! Factor Music Words -- notation-level form formatters.
!
! The music.forms formatters lifted from phrases to notation:
! these operate on voice-part values (bars of events) and preserve
! spelling, marks, and bar structure, so the result still engraves
! through music.notation.lilypond and sounds through
! music.notation.sounding.
!
! Retrograde, augmentation/diminution, and inversion also live
! here, as re-notation transforms (NOTATION-DESIGN.md s.9): the
! voice is flattened to a slot stream (repeat-sections expanded),
! transformed, then re-barred with durations decomposed into
! writable values and ties re-split at barlines. Inversion needs
! no re-barring (durations are untouched), so it preserves bars,
! repeats, and jump signs exactly, like transposition.
!
! Naming: formatters carry the -notation suffix so this vocabulary
! can be imported together with music.forms without collisions.
! The building blocks (seq-voices, transpose-voice, delay-voice,
! voice-total-beats, and the re-notation words) need no suffix.
USING: accessors arrays assocs combinators kernel locals math
       math.functions math.order music.notation.model
       music.notation.tuning sequences strings vectors ;
IN: music.notation.forms

! --- measuring ---

<PRIVATE

! Real time in beats, repeats expanded: each alternative plays
! the body once more. Grace notes count 0, tuplets scale.
! With repeats? f (the jumped-back pass of a D.C./D.S.)
! a repeat-section counts body plus last ending once.
DEFER: (event-beats)

:: (events-beats) ( events repeats? -- beats )
    events [ repeats? (event-beats) ] map sum ;

:: (event-beats) ( event repeats? -- beats )
    {
        { [ event grace-event? ] [ 0 ] }
        { [ event tuplet-group? ]
          [ event events>> repeats? (events-beats)
            event scale>> * ] }
        { [ event repeat-section? ]
          [ event body>> repeats? (events-beats) :> body
            repeats? [
                event alternatives>>
                [ repeats? (events-beats) body + ] map sum
            ] [
                body event alternatives>> dup empty?
                [ drop { } ] [ last ] if
                repeats? (events-beats) +
            ] if ] }
        { [ event note-event? event chord-event? or
            event rest-event? or ]
          [ event duration>> 4 * ] }
        [ 0 ]
    } cond ;

PRIVATE>

! Performed length: a D.C./D.S. jump expands through the
! voice's performance plan, as in the sounding
! projection.
:: voice-total-beats ( voice -- beats )
    voice voice-performance-plan [| entry |
        entry first voice bars>> ?nth
        [ events>> entry second (events-beats) ] [ 0 ] if*
    ] map sum ;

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

! Bar key signatures transpose with the voice: the tonic
! pitch goes through the same quotation as note pitches.
! Other bar attributes (meter, clef) are not pitches and
! carry over unchanged, cloned so the original bar and
! everything shared with it stay intact.
:: (map-bar-pitches) ( bar quot -- bar' )
    bar clone dup events>> quot (map-events) >>events
    dup attributes>> [ clone ] [ f ] if* >>attributes :> bar'
    bar bar-key [
        clone dup tonic>> quot call( p -- p' ) >>tonic
        bar' swap bar-with-key
    ] [ bar' ] if* ;

:: (map-voice-pitches) ( voice quot -- voice' )
    voice bars>> [ quot (map-bar-pitches) ] map
    voice stem>> voice-part boa ;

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
! On a transposing staff this moves the written pitch (and
! written key signatures); the staff's transposition
! interval is a staff slot, not a voice slot, and is
! unchanged when the voice goes back into its staff, so
! concert pitch moves by the same interval. To change
! what an instrument sounds at without moving the written
! part, change the staff transposition instead; to move
! the written part so concert pitch stays, transpose the
! voice by the inverse interval. Score wrappers clone
! staves and groups, preserving their transpositions.
:: transpose-voice ( voice interval -- voice' )
    voice [ interval transpose ] (map-voice-pitches) ;

! diatonic-transpose-voice: tonal transposition. The step shifts
! and the ratio is re-resolved in the current tuning context, so
! a fourth of steps above B (in C) is F natural, staying in key.
! Comma deviation from the table is preserved (see above).
:: diatonic-transpose-voice ( voice dstep -- voice' )
    voice [ dstep (diatonic-shift) ] (map-voice-pitches) ;

! Event-sequence transposition, the stream-level counterpart
! of the voice words: a flat sequence of events and stream
! markers (barline, key/time/clef/staff changes, jump signs) as
! comma collection produces it. Every pitch moves -- chord
! heads and pitches inside tuplets and repeats included --
! and a key-change marker's tonic moves with it; other
! markers and rests carry over unchanged. Nothing is
! mutated. Emitted factored programs (music.notation.emit)
! call these to share one definition across transposed
! variants of a pattern.
<PRIVATE

:: (transpose-event) ( event quot -- event' )
    event key-change-marker? [
        event clone event tonic>> quot call( p -- p' ) >>tonic
    ] [ event quot (map-event-pitches) ] if ;

PRIVATE>

:: transpose-events ( events interval -- events' )
    events [ [ interval transpose ] (transpose-event) ] map ;

:: diatonic-transpose-events ( events dstep -- events' )
    events [ [ dstep (diatonic-shift) ] (transpose-event) ]
    map ;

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

! --- re-notation: retrograde, augmentation, inversion ---
!
! The transforms below flatten a voice to a stream of slots
! (note/chord/rest/tuplet/grace events with their real
! durations; repeat-sections expand, barline markers inside
! repeats become bar boundaries), transform the stream, and
! re-bar it: durations are decomposed into writable values
! (decompose-duration) and notes/chords are tie-split at
! barlines, rests split without ties.
!
! Decisions, by transform:
! - retrograde-voice mirrors the bar structure: bar durations
!   come back in reverse order (a pickup becomes a final short
!   bar), events reverse, ties reverse (merged sounding
!   durations are preserved), span marks swap start/end
!   (hairpins also flip cresc<->dim, including a hairpin closed
!   by a dynamic), dynamics and other marks move with their
!   note, and grace notes stay attached to the main note they
!   precede. Ottava intervals mirror as intervals; an ottava
!   starting on the very first event has no event after the
!   reversed span to carry ottava-end, so the end mark is
!   dropped (engraving stays correct, validation flags the
!   unclosed span).
! - augment-voice / diminish-voice scale every duration by a
!   positive rational factor and re-bar to the meter: the
!   meter is inferred from the voice (a time change on the
!   first bar, else the most common bar total), a short first
!   bar is treated as a pickup and scaled with the music
!   (absorbed into full bars once it reaches the meter), and
!   a final remainder bar may be short. Grace durations are
!   not scaled; tuplets keep their scale and label with inner
!   durations scaled, and a tuplet that would cross a
!   re-barred barline is an error rather than a split.
!   Score wrappers take meter and pickup from the score
!   header instead of inferring them.
! - invert-voice reflects pitches strictly about an axis
!   pitch (step, semi, and ratio all negate: the interval
!   from the axis is negated); diatonic-invert-voice reflects
!   steps about an axis step, the alter accompanies, and the
!   ratio is re-resolved from the tuning table with comma
!   deviation preserved, exactly as diatonic-transpose-voice.
!   Bars, repeats, jump signs, and meter/clef attributes are
!   preserved; key-signature tonics invert with the notes.
! - Bar attributes in retrograde/augmentation: the first
!   bar's key/time/clef declarations are kept on the new
!   first bar; mid-voice changes are dropped, mid-bar
!   clef-change and staff-change markers included
!   (spelling and sounding are unaffected; accidental
!   display and meter validation follow the initial
!   context), and jump signs
!   are dropped. A voice carrying a D.C./D.S. instruction is
!   an error for retrograde/augmentation -- expand or remove
!   the jump first -- while inversion preserves it.
! - Spans crossing a tuplet boundary, and ties across a
!   tuplet boundary in retrograde, are not supported (the
!   latter is an error). Invalid spans (unmatched ends,
!   unclosed hairpins) may not survive reversal.
! - Decomposition is beat-aware when the meter is known
!   (decompose-duration-at): pieces show the beat, the
!   middle of an even-group bar, and compound beat groups,
!   instead of merely using the fewest pieces. The meter
!   comes from the voice's first-bar time declaration or
!   the score header; without one it is inferred from the
!   bar duration (3/4 reads as 3/4, not 6/8), and inside
!   tuplets decomposition stays fewest-pieces.
! The original voice is never mutated.

<PRIVATE

! Writable durations are base values 1..1/64 with up to two
! dots (the LilyPond projection's set), scaled by 256 so
! every coin is an integer: 7/4 is 448, a double-dotted
! 64th is 7. Decomposition is exact coin change with the
! fewest pieces, preferring larger pieces first; greedy
! largest-first is not exact (5/128 needs 3/128 + 1/64,
! not 1/32 + an unwritable remainder).
CONSTANT: writable-coins
    { 448 384 256 224 192 128 112 96 64 56 48 32
      28 24 16 14 12 8 7 6 4 }

! counts[i] is the fewest writable pieces summing to i
! (in 1/256 units), or f when i cannot be written.
:: (coin-counts) ( n -- counts )
    n 1 + f <array> :> counts
    0 0 counts set-nth
    n <iota> [| i |
        i counts nth [
            :> pieces
            writable-coins [| coin |
                i coin + n <= [
                    i coin + counts nth :> old
                    old [ pieces 1 + old < ] [ t ] if [
                        pieces 1 + i coin + counts set-nth
                    ] when
                ] when
            ] each
        ] when*
    ] each
    counts ;

:: (decompose-coins) ( n counts -- coins )
    n zero? [ { } ] [
        writable-coins [| coin |
            coin n <=
            [ n coin - counts nth n counts nth 1 - = ]
            [ f ] if
        ] find nip :> coin
        n coin - counts (decompose-coins) coin prefix
    ] if ;

! A duration in 1/256 units, or throw: positive and an
! exact multiple of 1/256 (writability is checked by the
! decomposition itself).
:: (scaled-duration) ( duration -- n )
    duration dup number? [ 0 > ] [ drop f ] if
    [ "duration must be positive" throw ] unless
    duration 256 * :> scaled
    scaled integer?
    [ "duration is not a multiple of 1/256" throw ] unless
    scaled ;

PRIVATE>

! decompose-duration writes a duration (fraction of a whole
! note) as writable note values -- base 1..1/64 with up to
! two dots -- fewest pieces first, larger pieces preferred:
! 3/4 is { 3/4 }, 5/16 is { 1/4 1/16 }, 2 is { 7/4 1/4 }.
! Throws when the duration is not positive, not a multiple
! of 1/256, or not representable at all (5/256, 1/12):
! re-notation never approximates a duration.
:: decompose-duration ( duration -- durations )
    duration (scaled-duration) :> scaled
    scaled (coin-counts) :> counts
    scaled counts nth
    [ scaled counts (decompose-coins) [ 256 / ] map ]
    [ "duration cannot be written as note values" throw ] if ;

<PRIVATE

! --- beat-aware decomposition ---
! All quantities in 1/256 units. A meter { beats type }
! has bar = beats * 256/type; compound meters (beats a
! multiple of 3 above 3: 6/8, 9/8, 12/8, 6/4, ...) group
! in threes, simple meters group by the beat unit. A piece
! at local position p (within the bar) of length d breaks
! a readability rule when it
! - crosses the barline,
! - crosses a compound group boundary (unless it fills
!   the whole bar),
! - crosses the middle of an even-group bar from before
!   the bar start (a half note on beat 2 of 4/4; a dotted
!   half from beat 1 may cross),
! - is unaligned: p is not a multiple of d, and not a
!   beat-group start with d a multiple of the group (a
!   half note on beat 2 of 3/4 is aligned, a quarter on
!   the second eighth of a beat is not).
! Decomposition minimizes (rule breaks, pieces, then
! prefers split points on stronger boundaries) by exact
! dynamic programming over the writable coins, so a
! duration no readable writing exists for still comes out
! exact with the fewest breaks, never approximated.

:: (meter-units) ( meter -- bar group compound? groups )
    meter first2 :> beat-type :> beats
    beats 256 beat-type /i * :> bar
    beats 3 > beats 3 mod zero? and :> compound?
    compound? [ 3 256 beat-type /i * ]
    [ 256 beat-type /i ] if :> group
    bar group compound? bar group /i ;

:: (piece-violations) ( pos coin bar group compound? groups -- n )
    pos bar mod :> local
    local coin + bar > 1 0 ?
    compound? local zero? coin bar = and not and
    [ local group /i local coin + 1 - group /i = not ]
    [ f ] if 1 0 ? +
    groups even? groups 2 >= and
    [ local bar 2 / < local coin + bar 2 / > and
      local zero? not and ]
    [ f ] if 1 0 ? +
    local coin mod zero?
    local group mod zero? coin group mod zero? and or
    not 1 0 ? + ;

! Strength of a split point inside the bar, for tie-breaks:
! barline, bar middle, group start, beat unit, half beat.
:: (boundary-strength) ( pos bar group groups beat-unit -- n )
    pos bar mod :> local
    {
        { [ local zero? ] [ 5 ] }
        { [ groups even? local bar 2 / = and ] [ 4 ] }
        { [ local group mod zero? ] [ 3 ] }
        { [ local beat-unit mod zero? ] [ 2 ] }
        { [ local beat-unit 2 /i mod zero? ] [ 1 ] }
        [ 0 ]
    } cond ;

:: (beat-coins) ( n prev -- coins )
    n zero? [ { } ] [
        n prev nth :> coin
        n coin - prev (beat-coins) coin suffix
    ] if ;

PRIVATE>

! decompose-duration-at is decompose-duration aware of
! where in the bar the duration starts: position is the
! offset from the bar start (for a pickup, its place in
! the full meter -- a quarter pickup in 4/4 is at 3/4),
! meter a time signature { beats beat-type }. Pieces show
! the beat, the middle of an even-group bar, and compound
! beat groups: a half note at 1/4 in 4/4 is { 1/4 1/4 },
! at 0 or 1/2 it stays { 1/2 }; a half note at 0 in 6/8
! is { 3/8 1/8 }; a dotted quarter at 1/4 in 4/4 is
! { 1/4 1/8 }. A duration crossing the barline splits
! there. Exact or an error, as decompose-duration;
! position must be a non-negative multiple of 1/256.
:: decompose-duration-at ( duration position meter -- durations )
    duration (scaled-duration) :> n
    position number?
    [ position 0 >= position 256 * integer? and ] [ f ] if
    [ "position must be a non-negative multiple of 1/256"
      throw ] unless
    position 256 * :> start
    meter check-time-signature (meter-units)
    :> groups :> compound? :> group :> bar
    256 meter second /i :> beat-unit
    ! cost encodes (violations, pieces, -split strength)
    ! as one integer: each field outweighs the next field's
    ! whole range for this n.
    n 10 + 10 * :> piece-weight
    piece-weight n 10 + * :> violation-weight
    n 1 + f <array> :> costs
    n 1 + f <array> :> prev
    0 0 costs set-nth
    n <iota> [| i |
        i costs nth [
            :> cost
            writable-coins [| coin |
                i coin + n <= [
                    i coin + :> j
                    start i + coin bar group compound? groups
                    (piece-violations) violation-weight *
                    cost + piece-weight +
                    j n < [
                        start j + bar group groups beat-unit
                        (boundary-strength) -
                    ] when :> new-cost
                    j costs nth :> old-cost
                    old-cost [ new-cost old-cost < ] [ t ] if [
                        new-cost j costs set-nth
                        coin j prev set-nth
                    ] when
                ] when
            ] each
        ] when*
    ] each
    n costs nth
    [ n prev (beat-coins) [ 256 / ] map ]
    [ "duration cannot be written as note values" throw ] if ;

<PRIVATE

! A slot is one flattened event with its real duration
! (whole-note fraction, tuplet scaling applied, grace 0)
! and its tie-out flags with tie marks stripped from the
! event: a boolean for a note, one boolean per head for a
! chord, f for rests, tuplets, and grace notes. Re-barring
! re-adds tie marks between split pieces and from the
! final piece according to tie-out.
TUPLE: renot-slot event duration tie-out ;

: (strip-tie-marks) ( marks -- marks' )
    [ kind>> "tie" = not ] filter ;

:: (strip-ties) ( event -- event' )
    event tuplet-group? [ event clone ] [
        event clone dup marks>> (strip-tie-marks) >>marks
        dup chord-event? [
            dup heads>> [
                clone dup marks>> (strip-tie-marks) >>marks
            ] map >>heads
        ] when
    ] if ;

:: (event-tie-out) ( event -- tie-out )
    {
        { [ event note-event? ]
          [ event marks>> "tie" has-mark? ] }
        { [ event chord-event? ]
          [ event heads>> [
                marks>> "tie" has-mark?
                event marks>> "tie" has-mark? or
            ] map ] }
        [ f ]
    } cond ;

TUPLE: flatten-state slots boundaries time ;

: <flatten-state> ( -- state )
    V{ } clone V{ 0 } clone 0 flatten-state boa ;

DEFER: (flatten-events)

:: (flatten-event) ( state event -- )
    {
        { [ event barline-marker? ]
          [ state time>> state boundaries>> push ] }
        { [ event repeat-section? ]
          [ event alternatives>> [| alt |
                state event body>> (flatten-events)
                state alt (flatten-events)
            ] each ] }
        { [ event jump-marker? ]
          [ "jump marker inside events; re-notation needs it on a bar"
            throw ] }
        { [ event clef-change-marker?
            event staff-change-marker? or ]
          [ ] }
        { [ event note-event? event chord-event? or
            event rest-event? or event tuplet-group? or ]
          [ event event-duration :> duration
            event grace-event? duration 0 > or
            [ "event duration is missing or not positive; normalize first"
              throw ] unless
            event (strip-ties) duration
            event grace-event? [ f ] [ event (event-tie-out) ] if
            renot-slot boa state slots>> push
            state state time>> duration + >>time drop ] }
        [ "unsupported event in re-notation" throw ]
    } cond ;

:: (flatten-events) ( state events -- )
    events [| event | state event (flatten-event) ] each ;

! Flatten a voice: slots in played order (repeats expanded)
! and bar boundary times (0, each barline inside a repeat,
! and each bar end), so bar durations are successive diffs.
:: (flatten-voice) ( voice -- slots boundaries )
    <flatten-state> :> state
    voice bars>> [| bar |
        state bar events>> (flatten-events)
        state time>> state boundaries>> push
    ] each
    state slots>> >array state boundaries>> >array ;

: (flatten-event-seq) ( events -- slots )
    <flatten-state> [ swap (flatten-events) ] keep
    slots>> >array ;

: (boundary-durations) ( boundaries -- durations )
    dup but-last swap rest zip [ first2 swap - ] map ;

:: (check-no-jump) ( voice -- )
    voice voice-jump-markers
    [ first jump-instruction-kind? ] any?
    [ "re-notation does not support D.C./D.S. jumps; expand or remove the jump first"
      throw ] when ;

! The first bar's key/time/clef declarations, cloned, or f.
! Jump signs never carry over to a re-barred voice.
:: (initial-attributes) ( voice -- attributes/f )
    voice bars>> dup empty? [ drop f ] [
        first attributes>> :> source
        source [
            H{ } clone :> attrs
            { "key" "time" "clef" } [| key |
                key source at [ clone key attrs set-at ] when*
            ] each
            attrs dup assoc-empty? [ drop f ] when
        ] [ f ] if
    ] if ;

PRIVATE>

<PRIVATE

! --- re-barring ---
! Walk slots filling bars of given durations (explicit list,
! for retrograde's mirrored bars) or of a meter with a
! possibly shorter first bar (augmentation). Notes/chords
! split at barlines and into writable pieces, tied between
! pieces; rests split untied (spacer marks on every piece).
! When the time signature is known, pieces decompose
! beat-aware at their position in the bar
! (decompose-duration-at); offset is the first bar's start
! position in the meter (a pickup complement), 0 for
! later bars and for explicit target bars. Marks partition
! across pieces: span ends and fermata go to the last
! piece, everything else (dynamics, span starts,
! ottava/pedal ends, text) to the first, spacer to all; a
! single piece keeps the original marks in order. Grace
! notes wait and print in the bar of the main note they
! precede; trailing grace notes stay in the final bar.
! Tuplets are atomic: one crossing a barline is an error.

TUPLE: rebar-state bars current remaining targets meter
    graces time bar-length offset ;

:: <rebar-state> ( targets meter first-bar time offset -- state )
    targets [
        targets unclip :> target :> rest-targets
        V{ } clone V{ } clone target rest-targets f
        V{ } clone time target offset rebar-state boa
    ] [
        V{ } clone V{ } clone first-bar f meter
        V{ } clone time first-bar offset rebar-state boa
    ] if ;

:: (rebar-finish-bar) ( state -- )
    state current>> >array f bar boa state bars>> push
    state V{ } clone >>current drop ;

:: (rebar-next-bar) ( state -- )
    state (rebar-finish-bar)
    state targets>> [
        dup empty?
        [ drop "re-barring ran out of bars" throw ]
        [ unclip :> target :> rest-targets
          state target >>remaining drop
          state rest-targets >>targets drop
          state target >>bar-length drop
          state 0 >>offset drop ]
        if
    ] [
        state state meter>> >>remaining drop
        state state meter>> >>bar-length drop
        state 0 >>offset drop
    ] if* ;

:: (rebar-ensure-space) ( state -- )
    state remaining>> zero? [
        state (rebar-next-bar) state (rebar-ensure-space)
    ] when ;

:: (rebar-flush-graces) ( state -- )
    state graces>> [ state current>> push ] each
    state V{ } clone >>graces drop ;

CONSTANT: last-piece-mark-kinds
    { "slur-end" "phrase-slur-end" "cresc-end" "dim-end"
      "beam-end" "fermata" }

:: (piece-marks) ( marks first? last? -- marks' )
    marks [| mark |
        mark kind>> "spacer" =
        first? mark kind>> last-piece-mark-kinds member? not
        and or
        last? mark kind>> last-piece-mark-kinds member? and or
    ] filter ;

: (with-tie) ( marks -- marks' ) "tie" <mark> suffix ;

:: (emit-piece) ( state slot duration first? -- event )
    slot event>> :> event
    event marks>> first? f (piece-marks) :> marks
    {
        { [ event note-event? ]
          [ event pitch>> duration marks (with-tie)
            note-event boa ] }
        { [ event chord-event? ]
          [ event heads>> [| head |
                head clone
                first? [ head marks>> ] [ { } ] if (with-tie)
                >>marks
            ] map duration marks chord-event boa ] }
        [ duration marks rest-event boa ]
    } cond
    dup state current>> push ;

! The final piece of a split slot: last-piece marks (all
! marks in original order when there is only one piece)
! and the slot's own tie-out instead of the tentative
! internal tie every emitted piece carries.
:: (fix-last-piece) ( slot pieces -- )
    pieces last :> piece
    pieces length 1 = :> single?
    piece slot event>> marks>> single? t (piece-marks)
    >>marks drop
    slot event>> note-event? slot tie-out>> and [
        piece dup marks>> (with-tie) >>marks drop
    ] when
    slot event>> chord-event? [
        piece heads>> slot tie-out>> zip [| pair |
            pair first
            single?
            [ pair first marks>> (strip-tie-marks) ]
            [ { } ] if
            pair second [ (with-tie) ] when >>marks drop
        ] each
    ] when ;

:: (rebar-slot) ( state slot -- )
    slot event>> grace-event? [
        slot event>> state graces>> push
    ] [
        state (rebar-ensure-space)
        state (rebar-flush-graces)
        slot event>> tuplet-group? [
            slot duration>> state remaining>> >
            [ "tuplet crosses a re-barred barline" throw ] when
            slot event>> state current>> push
            state state remaining>> slot duration>> -
            >>remaining drop
        ] [
            slot duration>> :> left!
            V{ } clone :> pieces
            [ left 0 > ] [
                state (rebar-ensure-space)
                left state remaining>> min :> chunk
                state offset>> state bar-length>> +
                state remaining>> - :> position
                state time>> :> time
                time [ chunk position time decompose-duration-at ]
                [ chunk decompose-duration ] if
                [| piece-duration |
                    state slot piece-duration pieces empty?
                    (emit-piece) pieces push
                ] each
                left chunk - left!
                state state remaining>> chunk - >>remaining drop
            ] while
            slot pieces (fix-last-piece)
        ] if
    ] if ;

:: (rebar-finish) ( state -- bars )
    state (rebar-flush-graces)
    state current>> empty? state bars>> empty? not and
    state targets>> dup [ empty? ] [ drop t ] if and
    [ ] [ state (rebar-finish-bar) ] if
    state targets>> [
        [ drop { } f bar boa state bars>> push ] each
    ] when*
    state bars>> >array ;

:: (rebar-slots) ( slots targets meter first-bar time offset -- bars )
    targets meter first-bar time offset <rebar-state> :> state
    slots [| slot | state slot (rebar-slot) ] each
    state (rebar-finish) ;

! A time signature guessed from a bar duration alone:
! whole bar is 4/4, otherwise the reduced fraction reads
! as beats/type (3/4, 9/8, 5/8 keep their shape; 6/8 and
! 12/8 collapse to 3/4 and 3/2, so a declared signature
! always wins over this guess). f when no signature fits.
:: (duration>time-signature) ( duration -- time/f )
    duration 1 = [ { 4 4 } ] [
        duration numerator duration denominator 2array :> time
        time valid-time-signature? [ time ] [ f ] if
    ] if ;

PRIVATE>

! rebar-events re-bars a flat event stream (repeat-sections
! expand, barline markers are ignored) into bars of meter
! duration with a first bar of first-bar duration (both
! whole-note fractions; pass meter twice for no pickup).
! Notes/chords tie-split at barlines and into beat-aware
! writable durations, rests split untied at readable
! boundaries, grace notes stay with the following main
! note, and a tuplet crossing a barline is an error. The
! final bar may be short. A first bar shorter than the
! meter is a pickup: its events sit at the end of the
! meter for decomposition. The time signature is guessed
! from the meter duration (see rebar-events/time to state
! it exactly, e.g. 6/8).
:: rebar-events ( events meter first-bar -- bars )
    meter dup number? [ 0 > ] [ drop f ] if
    first-bar dup number? [ 0 > ] [ drop f ] if and
    [ "meter and first bar must be positive durations" throw ]
    unless
    events (flatten-event-seq) f meter first-bar
    meter (duration>time-signature)
    first-bar meter < [ meter first-bar - ] [ 0 ] if
    (rebar-slots) ;

! rebar-events/time is rebar-events with the time signature
! stated, so compound groupings (6/8, 12/8) decompose
! beat-aware exactly instead of by the duration guess.
:: rebar-events/time ( events time first-bar -- bars )
    time check-time-signature drop
    first-bar dup number? [ 0 > ] [ drop f ] if
    [ "first bar must be a positive duration" throw ] unless
    time time-signature-duration :> meter
    events (flatten-event-seq) f meter first-bar time
    first-bar meter < [ meter first-bar - ] [ 0 ] if
    (rebar-slots) ;

<PRIVATE

! --- slot transforms ---

:: (pitch-same?) ( p1 p2 -- ? )
    p1 step>> p2 step>> =
    p1 semi>> p2 semi>> = and
    p1 ratio>> p2 ratio>> = and ;

:: (slot-pitches) ( slot -- pitches )
    slot event>> :> event
    {
        { [ event note-event? ] [ event pitch>> 1array ] }
        { [ event chord-event? ]
          [ event heads>> [ pitch>> ] map ] }
        [ { } ]
    } cond ;

:: (slot-tied-pitches) ( slot -- pitches )
    slot event>> :> event
    {
        { [ event note-event? ]
          [ slot tie-out>> [ event pitch>> 1array ]
            [ { } ] if ] }
        { [ event chord-event? ]
          [ event heads>> slot tie-out>> zip
            [ second ] filter [ first pitch>> ] map ] }
        [ { } ]
    } cond ;

! First sounding pitches and last tied pitches inside a
! tuplet, for the boundary-tie check.
:: (tuplet-boundary-pitches) ( event -- first-pitches tied-pitches )
    event events>> (flatten-event-seq)
    [ event>> grace-event? not ] filter :> inner
    inner empty? [ { } { } ] [
        inner first (slot-pitches)
        inner last (slot-tied-pitches)
    ] if ;

:: (check-tuplet-boundary) ( slot prev-tied -- )
    slot event>> tuplet-group? [
        slot event>> (tuplet-boundary-pitches)
        :> tied :> first-pitches
        tied empty? not
        prev-tied [| pitch |
            first-pitches [ pitch (pitch-same?) ] any?
        ] any? or
        [ "tie across a tuplet boundary cannot be retrograded"
          throw ] when
    ] when ;

! Span marks swap start/end under reversal; hairpins also
! flip direction. Ottava marks are removed here and
! re-placed as mirrored intervals (see (retro-additions)).
! Lyric syllables travel with their notes; hyphenation
! reverses (begin <-> end, middle and single unchanged)
! and the extender flag drops, since the notes it spanned
! now precede the syllable. Transposition, inversion,
! augmentation (first piece of a split) and fold-repeats
! carry lyric marks unchanged with their events.
CONSTANT: retro-mark-kinds
    H{ { "slur-start" "slur-end" } { "slur-end" "slur-start" }
       { "phrase-slur-start" "phrase-slur-end" }
       { "phrase-slur-end" "phrase-slur-start" }
       { "beam-start" "beam-end" } { "beam-end" "beam-start" }
       { "pedal-start" "pedal-end" }
       { "pedal-end" "pedal-start" }
       { "cresc-start" "dim-end" } { "cresc-end" "dim-start" }
       { "dim-start" "cresc-end" } { "dim-end" "cresc-start" } }

:: (retro-lyric-mark) ( mark -- mark' )
    mark value>> valid-lyric-syllable? [
        mark clone
        mark value>> clone
        mark value>> syllabic>> {
            { "begin" "end" } { "end" "begin" }
        } at [ >>syllabic ] [ ] if*
        f >>extend >>value
    ] [ mark clone ] if ;

:: (retro-marks) ( marks -- marks' )
    marks [| mark |
        mark kind>> { "ottava-start" "ottava-end" } member? not
    ] filter
    [| mark |
        mark lyric-mark? [ mark (retro-lyric-mark) ] [
            mark clone dup kind>> retro-mark-kinds at
            [ >>kind ] [ ] if*
        ] if
    ] map ;

:: (add-addition) ( additions index mark -- )
    index additions at { } or mark suffix
    index additions set-at ;

! Marks reversal must add rather than swap, keyed by the
! original slot index that carries them after reversal:
! a hairpin closed by a dynamic gains a reversed hairpin
! start on the dynamic's slot (appended after its marks,
! so the dynamic does not immediately close it), and each
! ottava interval [start, end) gains ottava-start with its
! level on original slot end-1 and ottava-end on original
! slot start-1 (dropped when the span starts the voice).
:: (retro-additions) ( slots -- additions )
    H{ } clone :> additions
    f :> hairpin!
    { } :> ottava-stack!
    slots [| slot index |
        slot event>> tuplet-group? not [
            slot event>> marks>> [| mark |
                mark kind>> :> kind
                {
                    { [ kind "cresc-start" = ]
                      [ "cresc" hairpin! ] }
                    { [ kind "dim-start" = ]
                      [ "dim" hairpin! ] }
                    { [ kind { "cresc-end" "dim-end" } member? ]
                      [ f hairpin! ] }
                    { [ kind dynamic-kinds member? hairpin and ]
                      [ additions index
                        hairpin "cresc" =
                        "dim-start" "cresc-start" ?
                        <mark> (add-addition)
                        f hairpin! ] }
                    { [ kind "ottava-start" = ]
                      [ ottava-stack index mark value>> 2array
                        suffix ottava-stack! ] }
                    { [ kind "ottava-end" = ]
                      [ ottava-stack empty? not [
                            ottava-stack unclip-last
                            :> interval ottava-stack!
                            additions index 1 -
                            "ottava-start" interval second
                            <mark-value> (add-addition)
                            interval first 0 > [
                                additions interval first 1 -
                                "ottava-end" <mark>
                                (add-addition)
                            ] when
                        ] when ] }
                    [ ]
                } cond
            ] each
        ] when
    ] each-index
    additions ;

! The tie-out a slot carries after reversal: the pitches
! the previous sounding slot tied into it. Grace slots are
! transparent (prev-tied carries over them); rests and
! tuplets break the chain.
:: (retro-tie-out) ( slot prev-tied -- tie-out )
    slot event>> :> event
    {
        { [ event note-event? ]
          [ prev-tied [ event pitch>> (pitch-same?) ] any? ] }
        { [ event chord-event? ]
          [ event heads>> [| head |
                prev-tied [ head pitch>> (pitch-same?) ] any?
            ] map ] }
        [ f ]
    } cond ;

DEFER: (retrograde-events)
DEFER: (augment-events)

:: (retrograde-slot) ( slot index additions prev-tied -- slot' )
    slot event>> tuplet-group? [
        slot clone
        slot event>> clone
        slot event>> events>> (retrograde-events) >>events
        >>event f >>tie-out
    ] [
        slot clone
        slot event>> clone
        dup marks>> (retro-marks)
        index additions at { } or append >>marks
        >>event
        slot prev-tied (retro-tie-out) >>tie-out
    ] if ;

! Grace slots group with the main slot they precede, so
! reversal moves the unit and the grace still precedes its
! main note; trailing grace notes form their own unit.
:: (grace-units) ( slots -- units )
    { } :> units! { } :> pending!
    slots [| slot |
        pending slot suffix pending!
        slot event>> grace-event? not [
            units pending suffix units! { } pending!
        ] when
    ] each
    pending empty? [ units ] [ units pending suffix ] if ;

:: (retrograde-slots) ( slots -- slots' )
    slots (retro-additions) :> additions
    { } :> prev-tied!
    slots [| slot index |
        slot prev-tied (check-tuplet-boundary)
        slot index additions prev-tied (retrograde-slot)
        slot event>> grace-event? not [
            slot (slot-tied-pitches) prev-tied!
        ] when
    ] map-index (grace-units) reverse concat ;

! Re-constitute a transformed inner event sequence (inside
! a tuplet) as one bar's events: no barlines, pieces split
! only into writable durations.
:: (slots>events) ( slots -- events )
    slots [ duration>> ] map sum :> total
    total 0 > [ total ] [ 1 ] if :> bar-duration
    slots f bar-duration bar-duration f 0 (rebar-slots)
    first events>> ;

: (retrograde-events) ( events -- events' )
    (flatten-event-seq) (retrograde-slots) (slots>events) ;

:: (augment-slot) ( slot factor -- slot' )
    slot event>> grace-event? [ slot ] [
        slot event>> tuplet-group? [
            slot clone
            slot event>> clone
            slot event>> events>> factor (augment-events)
            >>events >>event
            dup event>> event-duration >>duration
        ] [
            slot clone
            slot event>> clone
            slot event>> duration>> factor * >>duration
            >>event
            slot duration>> factor * >>duration
        ] if
    ] if ;

:: (augment-events) ( events factor -- events' )
    events (flatten-event-seq)
    [ factor (augment-slot) ] map (slots>events) ;

:: (check-factor) ( factor -- factor )
    factor dup number? [ 0 > ] [ drop f ] if
    [ factor ] [ "factor must be a positive number" throw ] if ;

! Assemble a re-barred voice, keeping the first bar's
! key/time/clef declarations on the new first bar.
:: (renotated-voice) ( voice slots targets meter first-bar time -- voice' )
    slots targets meter first-bar time 0 (rebar-slots) :> bars
    voice (initial-attributes) [
        bars first clone swap >>attributes 0 bars set-nth
    ] when*
    bars voice stem>> voice-part boa ;

! Meter inference for a bare voice: a time declaration on
! the first bar wins, else the most common positive bar
! total (ties: the largest), with the signature guessed
! from that duration. A first bar shorter than the meter,
! with some bar attaining it, is a pickup.
:: (infer-meter) ( voice durations -- meter pickup time )
    voice bars>> first bar-time :> declared
    declared [
        declared time-signature-duration
    ] [
        durations [ 0 > ] filter :> positive
        positive empty?
        [ "voice has no duration to infer a meter from" throw ]
        when
        positive { } [| kept duration |
            duration kept member? [ kept ]
            [ kept duration suffix ] if
        ] reduce [| duration |
            duration
            positive [ duration = ] filter length 2array
        ] map
        unclip [| best pair |
            pair second best second >
            pair second best second =
            pair first best first > and or
            pair best ? ] reduce first
    ] if :> meter
    durations first :> first-duration
    meter
    first-duration 0 > first-duration meter < and
    durations [ meter = ] any? and
    [ first-duration ] [ f ] if
    declared [ declared ]
    [ meter (duration>time-signature) ] if ;

:: (augment-voice/meter) ( voice factor meter first-bar time -- voice' )
    factor (check-factor) drop
    voice bars>> empty? [ voice clone ] [
        voice (check-no-jump)
        voice (flatten-voice) drop :> slots
        voice slots [ factor (augment-slot) ] map
        f meter first-bar time (renotated-voice)
    ] if ;

! The time signature a bare voice decomposes against: its
! first bar's declaration, else guessed from the longest
! bar duration.
:: (voice-time-signature) ( voice durations -- time/f )
    voice bars>> first bar-time [
    ] [
        durations supremum (duration>time-signature)
    ] if* ;

:: (retrograde-voice/time) ( voice time -- voice' )
    voice bars>> empty? [ voice clone ] [
        voice (check-no-jump)
        voice (flatten-voice) :> boundaries :> slots
        boundaries (boundary-durations) :> durations
        voice slots (retrograde-slots)
        durations reverse f f
        time [ time ]
        [ voice durations (voice-time-signature) ] if
        (renotated-voice)
    ] if ;

PRIVATE>

! retrograde-voice reverses a voice with re-notation: bar
! durations mirror (a pickup becomes a final short bar),
! ties reverse so merged sounding durations are preserved,
! span marks swap start/end (hairpins flip cresc<->dim),
! dynamics move with their note, grace notes stay with the
! main note they precede, and repeat-sections expand first.
! Mid-voice key/time/clef changes, mid-bar clef/staff
! markers and jump signs are
! dropped (the first bar's declarations are kept); a
! D.C./D.S. instruction is an error. See the re-notation
! note at the head of this section for the full contract.
:: retrograde-voice ( voice -- voice' )
    voice f (retrograde-voice/time) ;

! augment-voice scales every duration by factor (a positive
! rational) and re-bars to the meter inferred from the
! voice, tie-splitting at barlines and decomposing into
! writable durations. A pickup first bar scales with the
! music; grace durations do not scale; tuplets keep scale
! and label with inner durations scaled. The final bar may
! be short when the scaled total is not a multiple of the
! meter. augment-score takes meter and pickup from the
! score header instead of inferring them.
:: augment-voice ( voice factor -- voice' )
    factor (check-factor) drop
    voice bars>> empty? [ voice clone ] [
        voice (flatten-voice) :> boundaries drop
        voice boundaries (boundary-durations)
        (infer-meter) :> time :> pickup :> meter
        pickup [
            pickup factor * dup meter <
            [ ] [ drop meter ] if
        ] [ meter ] if :> first-bar
        voice factor meter first-bar time (augment-voice/meter)
    ] if ;

! diminish-voice is augment-voice with a factor below 1:
! durations shrink and re-bar to the same meter. It throws
! when a shrunk duration is no longer writable (a 64th
! halved, a triplet value thirded, and so on).
:: diminish-voice ( voice factor -- voice' )
    factor (check-factor) 1 <
    [ "diminish factor must be below 1" throw ] unless
    voice factor augment-voice ;

<PRIVATE

! Strict inversion about an axis pitch negates the
! interval from the axis in all three components:
! step' = 2*axis.step - step, semi likewise, and
! ratio' = axis.ratio^2 / ratio, so the ratio is the
! reciprocal about the axis.
:: (invert-pitch) ( p axis -- pitch' )
    axis step>> 2 * p step>> -
    axis semi>> 2 * p semi>> -
    axis ratio>> dup * p ratio>> / pitch boa ;

! Diatonic inversion reflects the step about an axis step;
! the alter accompanies the pitch and the ratio is
! re-resolved from the tuning table with comma deviation
! preserved, as in (diatonic-shift).
:: (diatonic-invert-pitch) ( p axis-step -- pitch' )
    axis-step 2 * p step>> - :> step'
    step' natural-semi p pitch-alter + :> semi'
    step' semi' spelled :> resolved
    p ratio>> p step>> p semi>> spelled ratio>> /
    :> deviation
    step' semi' resolved ratio>> deviation * pitch boa ;

DEFER: (map-score-item)

:: (map-score-item) ( item quot -- item' )
    item staff-group? [
        item clone
        item staves>> [ quot (map-score-item) ] map >>staves
    ] [
        item clone
        item voices>> [ quot call( v -- v' ) ] map >>voices
    ] if ;

:: (map-score-voices) ( score quot -- score' )
    score clone
    score staves>> [ quot (map-score-item) ] map >>staves ;

PRIVATE>

! invert-voice is strict inversion about an axis pitch:
! every pitch (chord heads, tuplets, repeats, and
! key-signature tonics included) reflects so the interval
! from the axis negates in step, semi, and ratio. Bars,
! durations, marks, repeats, and jump signs are preserved;
! the original voice is not mutated.
:: invert-voice ( voice axis -- voice' )
    voice [ axis (invert-pitch) ] (map-voice-pitches) ;

! diatonic-invert-voice is tonal inversion about an axis
! step (C4 is step 28): steps reflect, the alter
! accompanies each pitch, and ratios are re-resolved in
! the current tuning context with comma deviation
! preserved, so inversion stays in key where strict
! inversion would leave it.
:: diatonic-invert-voice ( voice axis-step -- voice' )
    voice [ axis-step (diatonic-invert-pitch) ]
    (map-voice-pitches) ;

! Retrograde inversion composes the two: invert, then
! retrograde (the operations commute; pitch reflection
! does not interact with event order).
:: retrograde-invert-voice ( voice axis -- voice' )
    voice axis invert-voice retrograde-voice ;

:: diatonic-retrograde-invert-voice ( voice axis-step -- voice' )
    voice axis-step diatonic-invert-voice retrograde-voice ;

! Score wrappers apply a transform to every voice of every
! staff and staff group. retrograde-score mirrors bars and
! re-derives the pickup: the new partial is the first
! bar's duration when it is shorter than the meter (the
! original final complement), else none -- so a pickup
! whose final bar was full ends with a short final bar,
! which validation flags. Voices are assumed bar-aligned.
:: retrograde-score ( score -- score' )
    score [ score time>> (retrograde-voice/time) ]
    (map-score-voices) :> score'
    score' score-voices dup empty? [ drop score' ] [
        first bars>> dup empty? [ drop score' ] [
            first bar-total :> first-duration
            score time>> time-signature-duration :> meter
            score'
            first-duration 0 > first-duration meter < and
            [ first-duration ] [ f ] if >>partial
        ] if
    ] if ;

! augment-score / diminish-score take the meter and pickup
! from the score header: the pickup scales with the music
! while it stays below the meter, then is absorbed into
! full bars and partial clears.
:: augment-score ( score factor -- score' )
    factor (check-factor) drop
    score time>> time-signature-duration :> meter
    score partial>> dup
    [ factor * dup meter < [ ] [ drop f ] if ]
    [ drop f ] if :> partial'
    partial' [ partial' ] [ meter ] if :> first-bar
    score [ factor meter first-bar score time>>
        (augment-voice/meter) ]
    (map-score-voices)
    partial' >>partial ;

:: diminish-score ( score factor -- score' )
    factor (check-factor) 1 <
    [ "diminish factor must be below 1" throw ] unless
    score factor augment-score ;

! invert-score also inverts the score tonic about the
! axis; the mode name is kept (as transposition keeps it),
! so accidental display follows the inverted tonic.
:: invert-score ( score axis -- score' )
    score [ axis invert-voice ] (map-score-voices)
    score tonic>> axis (invert-pitch) >>tonic ;

:: diatonic-invert-score ( score axis-step -- score' )
    score [ axis-step diatonic-invert-voice ]
    (map-score-voices)
    score tonic>> axis-step (diatonic-invert-pitch) >>tonic ;

:: retrograde-invert-score ( score axis -- score' )
    score axis invert-score retrograde-score ;

:: diatonic-retrograde-invert-score ( score axis-step -- score' )
    score axis-step diatonic-invert-score retrograde-score ;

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
    [ refrain episodes first
      refrain episodes rest rondo-notation 3array seq-voices ] if ;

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

! --- repeat folding ---
!
! fold-repeats is the notation-level counterpart of
! music.optimize: identical adjacent bar blocks fold into a
! repeat-section, so engraving shows \repeat volta instead of
! written-out repetitions. It lives here rather than in a new
! music.notation.optimize vocabulary because it is one more
! voice-to-voice transformation beside the formatters, and the
! design (NOTATION-DESIGN.md s.9) already frames folding as the
! inverse of the formatters' expansion.
!
! Equality is structural and total: two bars are identical when
! their events and attributes match recursively (attributes
! by key, values deep-equal). Bars carrying attributes (a
! key/meter/clef change) nevertheless never fold, not even
! with an identical bar: the repeat body carries events
! only, so folding would drop the change. -- pitch step,
! semi, and exact ratio, durations, chord heads, tuplet scale
! and label, repeat body and alternatives, and every mark's
! kind, value, and placement in order. A differing mark (a
! dynamic, a fingering, a tie) or a comma-shifted ratio
! therefore prevents folding. Sequence type (array vs vector)
! does not matter, only the elements.
!
! A plain repeat of count k is encoded as a repeat-section
! whose alternatives are k empty sequences: each alternative
! plays the body once more, so sounding expansion already
! yields k passes, and the LilyPond projection renders
! all-empty alternatives as \repeat volta k with no
! \alternative. Volta folds carry the real endings.
!
! The algorithm is greedy: enumerate every plain candidate
! (block of >= 1 bar repeated >= 2 times adjacently) and every
! volta candidate (body + ending, repeated with not-all-equal
! endings), apply the one that eliminates the most bars
! (ties: earliest start, then highest count, then longest
! block, then plain over volta), and repeat to a fixpoint.
! Each fold strictly shrinks the bar count, so it terminates.
! Greedy is not globally optimal, but the saving criterion
! makes the musically obvious fold win in practice.
!
! Candidate enumeration is cubic in the bar count (search runs
! on integer bar ids, so comparisons are cheap); phrase-length
! voices fold instantly, a synthetic 256-bar voice takes
! seconds.
!
! Span marks (slur, phrase slur, hairpin, beam, pedal,
! ottava) are checked against fold boundaries: a candidate
! is skipped -- not an error, other folds still apply --
! when its body or any volta alternative is not internally
! span-balanced (marks-span-balanced?), or when a dynamic
! inside the block would close a hairpin opened before it.
! So a span crossing into or out of the block prevents that
! fold, while a span balanced inside the block, wholly
! before/after it, or enclosing it without marks inside
! still folds. The check is conservative for volta: a span
! from the body into each ending does not fold, even though
! each playing would balance. Ties across the repeat
! boundary remain unchecked and engrave as written in the
! body.

<PRIVATE

DEFER: (deep=?)

:: (seq-deep=?) ( a b -- ? )
    a length b length =
    [ a b zip [ first2 (deep=?) ] all? ] [ f ] if ;

! Structural equality over the whole notation model.
! Bar attributes are assocs: same keys, deep-equal values
! (so identical key/time/clef changes compare equal here,
! even though fold-repeats still refuses to fold bars
! carrying them; see (bar-ids-step)).
:: (assoc-deep=?) ( a b -- ? )
    a assoc-size b assoc-size =
    [ a [| key value |
        key b key?
        [ key b at value swap (deep=?) ] [ f ] if
      ] assoc-all? ]
    [ f ] if ;

:: (deep=?) ( a b -- ? )
    {
        { [ a pitch? b pitch? and ]
          [ a step>> b step>> = a semi>> b semi>> = and
            a ratio>> b ratio>> = and ] }
        { [ a mark? b mark? and ]
          [ a kind>> b kind>> = a value>> b value>> (deep=?) and
            a placement>> b placement>> (deep=?) and ] }
        { [ a note-head? b note-head? and ]
          [ a pitch>> b pitch>> (deep=?)
            a marks>> b marks>> (seq-deep=?) and ] }
        { [ a note-event? b note-event? and ]
          [ a pitch>> b pitch>> (deep=?)
            a duration>> b duration>> = and
            a marks>> b marks>> (seq-deep=?) and ] }
        { [ a chord-event? b chord-event? and ]
          [ a heads>> b heads>> (seq-deep=?)
            a duration>> b duration>> = and
            a marks>> b marks>> (seq-deep=?) and ] }
        { [ a rest-event? b rest-event? and ]
          [ a duration>> b duration>> =
            a marks>> b marks>> (seq-deep=?) and ] }
        { [ a tuplet-group? b tuplet-group? and ]
          [ a events>> b events>> (seq-deep=?)
            a scale>> b scale>> = and
            a label>> b label>> = and ] }
        { [ a repeat-section? b repeat-section? and ]
          [ a body>> b body>> (seq-deep=?)
            a alternatives>> b alternatives>> (seq-deep=?) and ] }
        { [ a barline-marker? b barline-marker? and ] [ t ] }
        { [ a key-signature? b key-signature? and ]
          [ a tonic>> b tonic>> (deep=?)
            a mode>> b mode>> = and ] }
        { [ a key-change-marker? b key-change-marker? and ]
          [ a tonic>> b tonic>> (deep=?)
            a mode>> b mode>> = and ] }
        { [ a time-change-marker? b time-change-marker? and ]
          [ a time>> b time>> = ] }
        { [ a clef-change-marker? b clef-change-marker? and ]
          [ a clef>> b clef>> = ] }
        { [ a staff-change-marker? b staff-change-marker? and ]
          [ a staff>> b staff>> = ] }
        { [ a jump-marker? b jump-marker? and ]
          [ a kind>> b kind>> = ] }
        { [ a assoc? b assoc? and
            a sequence? not and b sequence? not and ]
          [ a b (assoc-deep=?) ] }
        { [ a bar? b bar? and ]
          [ a events>> b events>> (seq-deep=?)
            a attributes>> b attributes>> (deep=?) and ] }
        { [ a sequence? b sequence? and
            a string? not and b string? not and ]
          [ a b (seq-deep=?) ] }
        [ a b = ]
    } cond ;

PRIVATE>

! event= and bar= are the structural equality fold-repeats
! uses, exposed for tests and callers building on it.
: event= ( event1 event2 -- ? ) (deep=?) ;
: bar= ( bar1 bar2 -- ? ) (deep=?) ;

<PRIVATE

TUPLE: fold-candidate start block count alt-length volta? ;

:: (consumed) ( cand -- n )
    cand block>> cand alt-length>> + cand count>> * ;

: (saving) ( cand -- n ) (consumed) 1 - ;

:: (slice-of) ( seq start len -- slice )
    start start len + seq subseq ;

! Candidate search runs on bar ids, not bars: each distinct
! bar (by bar=) gets a small integer, so block comparisons
! are integer-sequence equality instead of deep compares.
! A bar carrying attributes (a key/time/clef change) gets
! a fresh id every time, so it never matches any bar, not
! even an identical one: folding it into a repeat body
! would drop the change (the body carries events only),
! and a change must sound/engrave exactly once at its bar.
! Bars after the change bar can still fold among
! themselves.
:: (bar-ids-step) ( state bar -- state' )
    state first2 :> ids :> reps
    bar attributes>> dup [ assoc-empty? not ] [ drop f ] if [
        reps bar suffix ids reps length suffix 2array
    ] [
        reps [ bar bar= ] find drop :> found
        found [ reps ids found suffix 2array ]
        [ reps bar suffix ids reps length suffix 2array ] if
    ] if ;

: (bar-ids) ( bars -- ids )
    { { } { } } [ (bar-ids-step) ] reduce second ;

:: (block-at=?) ( ids start block -- ? )
    ids start block length (slice-of) block = ;

:: (plain-count-from) ( ids start len block k -- k' )
    start len k * + :> pos
    pos len + ids length <= [
        ids pos block (block-at=?)
        [ ids start len block k 1 + (plain-count-from) ] [ k ] if
    ] [ k ] if ;

:: (plain-count) ( ids start len -- k )
    ids start len ids start len (slice-of) 1
    (plain-count-from) ;

:: (volta-endings-from) ( ids start len alt body endings -- endings' )
    start endings length len alt + * + :> pos
    pos len + alt + ids length <= [
        ids pos body (block-at=?) [
            ids start len alt body
            endings ids pos len + alt (slice-of) suffix
            (volta-endings-from)
        ] [ endings ] if
    ] [ endings ] if ;

:: (volta-endings) ( ids start len alt -- endings )
    ids start len alt ids start len (slice-of) { }
    (volta-endings-from) ;

:: (plain-candidate) ( ids start len -- cand/f )
    ids start len (plain-count) :> count
    count 2 >= [ start len count 0 f fold-candidate boa ] [ f ] if ;

:: (volta-candidate) ( ids start len alt -- cand/f )
    ids start len alt (volta-endings) :> endings
    endings length 2 >=
    endings [ endings first = ] all? not and
    [ start len endings length alt t fold-candidate boa ]
    [ f ] if ;

:: (candidates-for-block) ( ids start len -- cands )
    ids start len (plain-candidate) 1array
    ids length start - 2 /i len - :> max-alt
    max-alt 1 >= [
        max-alt <iota>
        [| i | ids start len i 1 + (volta-candidate) ] map append
    ] when [ ] filter ;

:: (candidates-at) ( ids start -- cands )
    ids length start - 2 /i :> max-len
    max-len 1 >= [
        max-len <iota>
        [| i | ids start i 1 + (candidates-for-block) ] map concat
    ] [ { } ] if ;

:: (all-candidates) ( ids -- cands )
    ids length <iota>
    [| start | ids start (candidates-at) ] map concat ;

! a better than b: most bars eliminated, then earliest start,
! highest count, longest block, plain over volta.
:: (better?) ( a b -- ? )
    {
        { [ a (saving) b (saving) > ] [ t ] }
        { [ a (saving) b (saving) < ] [ f ] }
        { [ a start>> b start>> < ] [ t ] }
        { [ a start>> b start>> > ] [ f ] }
        { [ a count>> b count>> > ] [ t ] }
        { [ a count>> b count>> < ] [ f ] }
        { [ a block>> b block>> > ] [ t ] }
        { [ a block>> b block>> < ] [ f ] }
        { [ a volta?>> not b volta?>> and ] [ t ] }
        [ f ]
    } cond ;

: (best-candidate) ( cands -- cand/f )
    dup empty? [ drop f ] [
        unclip [| best cand |
            cand best (better?) cand best ? ] reduce
    ] if ;

! Events of a bar block as one sequence, barline markers
! between bars (none trailing: the repeat implies the final
! barline).
: (bars>events) ( bars -- events )
    [ events>> ] map barline-marker new 1array join ;

:: (candidate-body) ( bars cand -- events )
    bars cand start>> cand block>> (slice-of) (bars>events) ;

:: (candidate-alternatives) ( bars cand -- alts )
    cand volta?>> [
        cand count>> <iota> [| j |
            bars
            cand start>> j cand block>> cand alt-length>> + * +
            cand block>> +
            cand alt-length>> (slice-of) (bars>events)
        ] map
    ] [ cand count>> [ { } ] replicate ] if ;

:: (apply-candidate) ( bars cand -- bars' )
    bars cand start>> head
    bars cand (candidate-body)
    bars cand (candidate-alternatives)
    repeat-section boa 1array f bar boa 1array append
    bars cand start>> cand (consumed) + tail append ;

: (bars-marks) ( bars -- marks )
    [ events>> ] map concat events-marks ;

! A voice carrying a D.C./D.S. instruction does not fold
! at all: written-out identical bars in the repeated
! section all play again on the jumped-back pass, while
! a folded repeat-section there is suppressed, so
! folding would change the sounding. Signs without an
! instruction are inert and do not block folding.
!
! A candidate folds only when no span crosses its boundary
! unbalanced: body and each alternative internally balanced,
! and no dynamic inside closing a hairpin opened before the
! block (a dynamic closes a hairpin, so the first playing
! would end a span the written repeat still shows open).
:: (candidate-span-ok?) ( bars cand -- ? )
    bars cand start>> head (bars-marks) span-open-counts
    :> prefix
    bars cand (candidate-body) events-marks :> body-marks
    bars cand (candidate-alternatives)
    [ events-marks ] map :> alt-marks
    body-marks marks-span-balanced?
    alt-marks [ marks-span-balanced? ] all? and
    "cresc" prefix at 0 or "dim" prefix at 0 or + 0 =
    body-marks alt-marks concat append
    [ kind>> dynamic-kinds member? ] any? not or and ;

! With no span marks anywhere the check cannot bite, so
! skip it and keep candidate search as cheap as before.
:: (fold-candidates) ( bars -- cands )
    bars (bar-ids) (all-candidates) :> cands
    bars (bars-marks) [ kind>> span-kinds key? ] any?
    [ cands [ bars swap (candidate-span-ok?) ] filter ]
    [ cands ] if ;

:: (fold-bars) ( bars -- bars' )
    bars (fold-candidates) (best-candidate) [
        :> cand
        bars cand (apply-candidate) (fold-bars)
    ] [ bars ] if* ;

PRIVATE>

! fold-repeats folds identical adjacent bar blocks in a voice
! into repeat-sections (plain or volta), greedily by bars
! eliminated, to a fixpoint. A candidate whose body or
! ending is not internally span-balanced, or whose dynamic
! would close a hairpin opened before the block, is skipped
! (see the span-boundary note above); other folds still
! apply. Sounding is unchanged; the original voice is not
! mutated (bars outside folds are shared, never modified).
! A voice with no adjacent repetition comes back with the
! same bars.
:: fold-repeats ( voice -- voice' )
    voice voice-jump-markers
    [ first jump-instruction-kind? ] any? [
        voice
    ] [
        voice bars>> (fold-bars) voice stem>> voice-part boa
    ] if ;

<PRIVATE

DEFER: (fold-item)

: (fold-item) ( item -- item' )
    dup staff-group? [
        clone dup staves>> [ (fold-item) ] map >>staves
    ] [
        clone dup voices>> [ fold-repeats ] map >>voices
    ] if ;

PRIVATE>

! fold-repeats-score folds every voice of every staff and
! staff group in a score.
:: fold-repeats-score ( score -- score' )
    score clone score staves>> [ (fold-item) ] map >>staves ;

