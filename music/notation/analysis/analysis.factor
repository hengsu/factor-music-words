! Factor Music Words -- comma / sonority analysis.
!
! The question this vocabulary answers: given a spelled score,
! which tuning table makes its simultaneities come out just?
! score-retune re-resolves every pitch ratio from its spelling
! (step/semi) under the score tonic and a named table, so the
! same notation can be re-voiced under each table; the
! sonority words then slice the sounding projection at each
! onset and measure how far the pitch classes that sound
! together sit from just intervals, in cents and in syntonic
! commas (81/80). analyze-tuning bundles the counts and the
! duration-weighted deviation for one table, so comparing
! tables is comparing tuning-analysis tuples.
!
! Retuning is pure table resolution: an explicit comma
! deviation written into a pitch (comma-up / comma-down) is
! dropped, because the spelling is all that survives. That is
! the point of the comparison -- it measures the table, not
! the performer's adjustments -- but a score whose commas are
! load-bearing will analyse as its unadjusted spelling.
USING: accessors arrays assocs combinators kernel locals math
       math.order music.notation.model music.notation.sounding
       music.notation.tuning namespaces sequences sorting
       strings ;
IN: music.notation.analysis

! One simultaneity: onset and duration in beats (the
! sounding projection's unit), ratios the distinct
! pitch-class ratios in [1,2), sorted ascending.
TUPLE: sonority onset duration ratios ;

! The per-table summary analyze-tuning returns: counts of
! three- and four-pitch-class sonorities and how many of
! them are exact, the duration-weighted mean deviation and
! the worst single deviation in cents, and worst, up to
! five sonorities ordered by their max deviation,
! descending (ties by onset).
TUPLE: tuning-analysis name sonorities triads exact-triads
       sevenths exact-sevenths mean-deviation max-deviation
       worst ;

! --- retuning ---

<PRIVATE

! Deep-copy a mark or attribute value: sequences and assocs
! are rebuilt, tuples cloned, strings and scalars shared.
! Sequence before assoc: an array answers assoc? too, and
! assoc-map on a plain array value (a metronome mark's
! { beat-duration bpm }) walks its elements as pairs.
DEFER: (clone-value)

:: (clone-value) ( value -- value' )
    value number? value string? or [ value ] [
        value sequence? [
            value [ (clone-value) ] map >array
        ] [
            value assoc? [
                value [| key elt | key elt (clone-value) ]
                assoc-map
            ] [
                value tuple? [ value clone ] [ value ] if
            ] if
        ] if
    ] if ;

: (clone-marks) ( marks -- marks' )
    [ clone dup value>> (clone-value) >>value ] map >array ;

! Re-resolve one pitch from its spelling. The caller
! (score-retune) sets the dynamic tonic/tuning context, so
! spelled does the table lookup; the old ratio, comma
! deviation included, is discarded.
: (respell) ( pitch -- pitch' )
    [ step>> ] [ semi>> ] bi spelled ;

:: (retune-head) ( head -- head' )
    head percussion-head? [
        head clone head marks>> (clone-marks) >>marks
    ] [
        head clone
        head pitch>> (respell) >>pitch
        head marks>> (clone-marks) >>marks
    ] if ;

DEFER: (retune-event)

: (retune-events) ( events -- events' )
    [ (retune-event) ] map >array ;

:: (retune-event) ( event -- event' )
    {
        { [ event note-event? ]
          [ event clone
            event pitch>> (respell) >>pitch
            event marks>> (clone-marks) >>marks ] }
        { [ event chord-event? ]
          [ event clone
            event heads>> [ (retune-head) ] map >array >>heads
            event marks>> (clone-marks) >>marks ] }
        { [ event rest-event? ]
          [ event clone
            event marks>> (clone-marks) >>marks ] }
        { [ event tuplet-group? ]
          [ event clone
            event events>> (retune-events) >>events ] }
        { [ event repeat-section? ]
          [ event clone
            event body>> (retune-events) >>body
            event alternatives>>
            [ (retune-events) ] map >array >>alternatives ] }
        { [ event key-change-marker? ]
          [ event clone
            event tonic>> (respell) >>tonic ] }
        ! Markers without pitches (barline, time, clef,
        ! staff-change, jump) and anything unknown: a
        ! shallow clone keeps the original unshared at the
        ! tuple level.
        [ event clone ]
    } cond ;

! A bar's key signature keeps its tonic spelling and
! re-resolves the tonic ratio like any other pitch; the
! remaining attributes (time, clef, jumps) are copied.
:: (retune-attributes) ( attributes -- attributes' )
    attributes [
        attributes [| key value |
            key
            key "key" = value key-signature? and [
                value clone value tonic>> (respell) >>tonic
            ] [ value (clone-value) ] if
        ] assoc-map
    ] [ f ] if ;

:: (retune-bar) ( bar -- bar' )
    bar clone
    bar events>> (retune-events) >>events
    bar attributes>> (retune-attributes) >>attributes ;

! Anchor segments for score-retune/anchored: an assoc of
! bar index to anchor pitch, or f for the plain retune.
! The anchor in force at a bar is the latest entry at or
! before it; before the first entry the score tonic rules.
SYMBOL: retune-anchors
retune-anchors [ f ] initialize

:: (anchor-at) ( index -- pitch/f )
    retune-anchors get :> anchors
    anchors [
        anchors keys [ index <= ] filter dup empty?
        [ drop f ] [ supremum anchors at ] if
    ] [ f ] if ;

! The tonic a transposing staff resolves under: the concert
! tonic (or anchor) shifted back by the transposition
! interval, spelling and ratio alike, so a written degree
! takes the table ratio of that degree over the written
! tonic and the interval then lands it on the same concert
! degree over the concert tonic.  Resolving written pitches
! under the concert tonic instead would re-read the written
! key as altered degrees of the concert key (a clarinet in
! A's written G, the dominant of written C, would take the
! harmonic-seventh degree over concert A and sound a
! septimal comma flat of the strings' E).  The interval
! itself is copied unchanged: it is the fixed
! written-to-concert factor, and with the written tonic
! derived from it the written tonic note sounds exactly at
! the concert tonic under every table.
:: (written-tonic) ( tonic interval/f -- pitch )
    interval/f [
        tonic step>> interval/f dstep>> -
        tonic semi>> interval/f dsemi>> -
        tonic ratio>> interval/f ratio>> / pitch boa
    ] [ tonic ] if ;

:: (retune-voice) ( voice home interval/f -- voice' )
    voice clone
    voice bars>> [| bar index |
        index (anchor-at) [ home ] unless* interval/f
        (written-tonic) [ bar (retune-bar) ] with-tonic
    ] map-index >array >>bars ;

: (clone-transposition) ( interval/f -- interval/f' )
    [ clone ] [ f ] if* ;

DEFER: (retune-item)

! A staff-group's transposition is inherited by the staves
! inside it that declare none of their own, as sounding
! defines it; the effective interval is what the voices
! resolve under.
:: (retune-item) ( item home inherited/f -- item' )
    item transposition>> [ inherited/f ] unless* :> interval/f
    item staff-group? [
        item clone
        item staves>> [ home interval/f (retune-item) ]
        map >array >>staves
        item transposition>> (clone-transposition)
        >>transposition
    ] [
        item clone
        item voices>> [ home interval/f (retune-voice) ]
        map >array >>voices
        item transposition>> (clone-transposition)
        >>transposition
    ] if ;

:: (retune-score) ( score name -- score' )
    score clone
    score tonic>> (respell) >>tonic
    name >>tuning-name
    score staves>> [ score tonic>> f (retune-item) ]
    map >array >>staves
    score time>> [ >array ] [ f ] if* >>time ;

PRIVATE>

! score-retune: a deep copy of score with every pitch ratio
! re-resolved from its spelling under the score tonic and
! the named tuning table (tuning-by-name resolves the name;
! an unknown name throws). Note and chord-head pitches, the
! score tonic, key-change marker tonics and bar key-signature
! tonics all keep their spelling and take the table ratio;
! the tonic's own ratio is the anchor and is preserved (its
! table degree is 1). A transposing staff resolves under
! its written tonic -- the concert tonic shifted back by
! the interval -- so written degrees keep their degree
! meaning at concert pitch (see (written-tonic)). Explicit
! comma deviations are dropped -- see the file header.
! Transposition intervals, marks,
! durations and structure are copied unchanged, the
! tuning-name slot is set to name, and the original score is
! not mutated or shared with the copy.
:: score-retune ( score name -- score' )
    score tonic>> pitch?
    [ "score-retune needs a tonic pitch" throw ] unless
    name tuning-by-name :> table
    score tonic>> [
        table [ f retune-anchors
            [ score name (retune-score) ] with-variable
        ] with-tuning
    ] with-tonic ;

! score-retune/anchored: score-retune with anchor segments.
! anchors is an assoc of bar index (0-based, the pickup bar
! is 0) to anchor pitch; from that bar on, ratios resolve
! under the anchor pitch as tonic -- its own ratio preserved
! -- until the next entry. This is how a dominant seventh
! on the dominant degree closes in the septimal table:
! under the home tonic its seventh degree is the table's
! minor seventh, but anchored at the dominant the same
! spelling is the harmonic seventh 7/4 above the root and
! the chord is exactly 4:5:6:7. The score tonic slot keeps
! the home tonic; only the segment ratios move. Anchor bar
! indices must be non-negative integers and values pitches.
:: score-retune/anchored ( score name anchors -- score' )
    score tonic>> pitch?
    [ "score-retune needs a tonic pitch" throw ] unless
    anchors [| bar anchor |
        bar dup integer? [ 0 >= ] [ drop f ] if
        anchor pitch? and
        [ "anchors must map bar indices to pitches" throw ]
        unless
    ] assoc-each
    name tuning-by-name :> table
    score tonic>> [
        table [ anchors retune-anchors
            [ score name (retune-score) ] with-variable
        ] with-tuning
    ] with-tonic ;

! --- sonorities ---

<PRIVATE

! Pitch-class reduction into [1,2) by exact octave
! division/multiplication, so rational ratios stay exact.
DEFER: (octave-reduce)

:: (octave-reduce) ( ratio -- ratio' )
    ratio dup number? [ 0 > ] [ drop f ] if
    [ "ratio is not positive" throw ] unless
    {
        { [ ratio 2 >= ] [ ratio 2 / (octave-reduce) ] }
        { [ ratio 1 < ] [ ratio 2 * (octave-reduce) ] }
        [ ratio ]
    } cond ;

: (dedupe) ( seq -- seq' )
    { } [| kept elt |
        elt kept member? [ kept ] [ kept elt suffix ] if
    ] reduce ;

! Pitch classes sounding at onset: events that have started
! and not yet ended, ratios octave-reduced, deduplicated
! (octave doublings collapse) and sorted.
:: (pitch-classes-at) ( events onset -- ratios )
    events [| event |
        event first onset <=
        onset event first event third + < and
    ] filter
    [ second (octave-reduce) ] map (dedupe) sort >array ;

! Every onset and end among the events: the boundaries at
! which the sounding pitch set can change.
: (boundaries) ( events -- seq )
    [ [ first ] map ] [ [ [ first ] [ third ] bi + ] map ] bi
    append
    (dedupe) sort ;

! How long the pitch set at onset lasts before the next
! boundary (an onset or an end), in beats.
:: (duration-at) ( boundaries onset -- duration )
    boundaries [ onset > ] filter
    dup empty? [ drop 0 ] [ infimum onset - ] if ;

! The sonority at onset, or f when fewer than two pitch
! classes sound there.
:: (sonority-at) ( events boundaries onset -- sonority/f )
    events onset (pitch-classes-at) :> ratios
    ratios length 2 >= [
        onset boundaries onset (duration-at) ratios
        sonority boa
    ] [ f ] if ;

PRIVATE>

! score-sonorities: one sonority per onset of the sounding
! projection (repeats and jumps expanded, transposing
! staves at concert pitch, grace notes already excluded)
! at which at least two pitch classes sound. A sonority's
! duration runs to the next onset or end among the sounding
! events, whichever comes first; a pitch set that merely
! persists past an end, with no new onset, is not re-sliced,
! so sustained harmony after a voice drops out contributes
! only its first slice.
:: score-sonorities ( score -- seq )
    score >sounding [ second number? ] filter :> events
    events (boundaries) :> boundaries
    events [ first ] map (dedupe) sort
    [| onset | events boundaries onset (sonority-at) ]
    map sift ;

! --- deviation from just intervals ---

! The just intervals a pairwise interval is measured
! against: the 5-limit chromatic set plus the septimal
! 7/6, 7/5 and 7/4, so a harmonic seventh is just here,
! not 31 cents flat of 9/5. Public: the Space sync dump
! (tools/sync-space-data.py) reads it from here.
CONSTANT: just-intervals
    { 1 16/15 10/9 9/8 7/6 6/5 5/4 4/3 7/5 3/2 8/5 5/3
      7/4 9/5 15/8 }

<PRIVATE

! Cents from the nearest just interval, absolute.
:: (interval-deviation) ( interval -- cents )
    just-intervals
    [ interval swap / ratio-cents abs ] map infimum ;

! Unordered pairs { a b } with a before b in the sequence.
:: (pairs) ( seq -- pairs )
    seq [| elt index |
        seq index 1 + tail [ elt swap 2array ] map
    ] map-index concat ;

PRIVATE>

! sonority-deviations: for each unordered pair of pitch
! classes, the interval between them (already in [1,2)
! after the quotient, both classes being in [1,2))
! measured against the nearest just interval, in cents.
! A sonority of fewer than two pitch classes (only
! constructible by hand; score-sonorities never returns
! one) has no deviations.
: sonority-deviations ( sonority -- seq )
    ratios>> (pairs)
    [ first2 swap / (interval-deviation) ] map ;

! The largest / mean pairwise deviation in cents; 0 when
! there are no pairs.
: sonority-max-deviation ( sonority -- cents )
    sonority-deviations
    dup empty? [ drop 0 ] [ supremum ] if ;

: sonority-mean-deviation ( sonority -- cents )
    sonority-deviations
    dup empty? [ drop 0 ] [ dup sum swap length / ] if ;

! comma-units: cents expressed in syntonic commas (81/80,
! 21.506 cents), the unit comma placement is argued in.
: comma-units ( cents -- x ) syntonic-comma ratio-cents / ;

! --- exact triads and septimal sevenths ---

<PRIVATE

! The pitch classes read from a candidate root: divided by
! the root, octave-reduced, sorted.
:: (rotation) ( ratios root -- seq )
    ratios [ root / (octave-reduce) ] map sort >array ;

! Exact pattern match under some rotation, rational
! equality throughout: meantone's rational fifth makes
! its thirds a hair off 5/4 and they correctly fail.
:: (matches-pattern?) ( sonority pattern -- ? )
    sonority ratios>> :> ratios
    ratios length pattern length = [
        ratios [| root |
            ratios root (rotation) pattern =
        ] any?
    ] [ f ] if ;

PRIVATE>

! The exact sonority patterns, by name: pitch-class ratios
! from a candidate root. Public for the Space sync dump.
CONSTANT: exact-patterns
    H{ { "major-triad" { 1 5/4 3/2 } }
       { "minor-triad" { 1 6/5 3/2 } }
       { "septimal-seventh" { 1 5/4 3/2 7/4 } } }

! exact-triad?: exactly three pitch classes forming a just
! major or minor triad under some rotation (inversions
! count).
:: exact-triad? ( sonority -- ? )
    sonority "major-triad" exact-patterns at (matches-pattern?)
    sonority "minor-triad" exact-patterns at (matches-pattern?)
    or ;

! exact-septimal-seventh?: exactly four pitch classes
! forming the harmonic seventh chord (4:5:6:7) under some
! rotation.
:: exact-septimal-seventh? ( sonority -- ? )
    sonority "septimal-seventh" exact-patterns at
    (matches-pattern?) ;

! --- per-table analysis ---

<PRIVATE

: (count-where) ( seq quot -- n ) filter length ; inline

: (pitch-class-count) ( sonority -- n ) ratios>> length ;

! Duration-weighted mean of the sonorities' mean
! deviations; 0 when nothing sounds together.
:: (weighted-mean-deviation) ( sonorities -- cents )
    sonorities [ duration>> ] map sum :> total
    total 0 = [ 0 ] [
        sonorities
        [ [ duration>> ] [ sonority-mean-deviation ] bi * ]
        map sum total /
    ] if ;

: (max-deviation) ( sonorities -- cents )
    [ sonority-max-deviation ] map
    dup empty? [ drop 0 ] [ supremum ] if ;

! Up to five sonorities by max deviation, descending; the
! onset breaks ties so the order is deterministic.
: (worst-sonorities) ( sonorities -- seq )
    [ dup sonority-max-deviation neg swap onset>> 2array ]
    sort-by dup length 5 min head ;

PRIVATE>

! analyze-tuning: retune score to the named table, slice
! its sonorities, and summarize. triads/sevenths count the
! sonorities with exactly three/four pitch classes,
! exact-triads/exact-sevenths how many of those are exact,
! mean-deviation is the duration-weighted mean over
! sonorities of sonority-mean-deviation, max-deviation the
! largest pairwise deviation anywhere, and worst the five
! most-deviant sonorities (see tuning-analysis). The
! original score is not mutated.
:: (summarize) ( name sonorities -- analysis )
    name
    sonorities
    sonorities [ (pitch-class-count) 3 = ] (count-where)
    sonorities [ exact-triad? ] (count-where)
    sonorities [ (pitch-class-count) 4 = ] (count-where)
    sonorities [ exact-septimal-seventh? ] (count-where)
    sonorities (weighted-mean-deviation)
    sonorities (max-deviation)
    sonorities (worst-sonorities)
    tuning-analysis boa ;

:: analyze-tuning ( score name -- analysis )
    name score name score-retune score-sonorities
    (summarize) ;

! analyze-tuning/anchored: analyze-tuning over the anchored
! retune, so a modulation or a dominant-seventh passage can
! be measured under the anchor it actually tonicizes.
:: analyze-tuning/anchored ( score name anchors -- analysis )
    name score name anchors score-retune/anchored
    score-sonorities (summarize) ;
