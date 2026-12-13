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
USING: accessors arrays assocs combinators kernel locals math
       math.functions math.order music.notation.model
       music.notation.tuning sequences strings ;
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

