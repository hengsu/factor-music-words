! Factor Music Words -- similarity layer (expectation
! tensor prototype).
!
! A comparison layer, not a change to the core model.
! Following Milne's expectation tensor (2011) and its
! multi-attribute extension (MAET, PsyArXiv preprint
! 2026), a collection of musical values is smoothed
! into a density: each value becomes a Gaussian bump
! whose width sigma models perceptual uncertainty.
! Similarity of two collections is the cosine of their
! densities (the normalized inner product); complexity
! is an entropy of one density. The tuple size r sets
! the summarization: r = 1 records which pitches are
! present, r = 2 which intervals sound together. The
! r = 2 density is the continuous analogue of the
! ratio-distribution vector (r = 2, relative, periodic,
! sigma -> 0, counted on exact ratios); here the same
! pairs are placed on the cents line and blurred, so
! near ratios partly overlap instead of falling into
! separate components.
!
! What this layer deliberately drops: spelling. Points
! are cents computed from the exact ratio
! (ratio-cents), so F sharp and G flat at different
! ratios are merely near or far, never distinct kinds.
! The core model keeps the distinction; this layer
! measures closeness after it is given up. Order is
! dropped too: a retrograde has the same r = 1 density
! as its original. Sigma has no perceptual calibration
! here -- it is a knob the analyst states, and the
! sweep word exists so its effect is shown, not hidden.
! Nothing in this vocabulary validates the perceptual
! model; it borrows the mathematics for comparison.
USING: accessors arrays assocs combinators hashtables kernel
       locals
       math math.constants math.functions math.order
       music.notation.analysis music.notation.develop
       music.notation.model music.notation.sounding
       sequences sorting ;
IN: music.notation.similarity

! The analysis specification, in the spirit of Milne's
! pre-MAET table: one row of choices, stated up front.
! sigma is the Gaussian width in cents. tuple-size is
! 1 (pitches) or 2 (simultaneous interval pairs).
! periodic? wraps the cents line at the octave (1200
! cents), so octave equivalence is exact. Setting
! equivalence-sigma (cents, f for none) softens that
! equivalence the MAET way -- the same value is given
! to a second, height attribute whose width is
! equivalence-sigma, so an octave displacement keeps
! only exp(-1200^2 / (4 * equivalence-sigma^2)) of its
! similarity: f is hard equivalence, a small value is
! nearly none. equivalence-sigma requires periodic?.
TUPLE: similarity-options sigma tuple-size periodic?
       equivalence-sigma ;

: <similarity-options> ( -- options )
    50 1 t f similarity-options boa ;

<PRIVATE

:: (check-sigma) ( sigma -- sigma )
    sigma dup number? [ 0 > ] [ drop f ] if
    [ "sigma must be a positive number of cents" throw ]
    unless sigma ;

:: (check-options) ( options -- options )
    options sigma>> (check-sigma) drop
    options tuple-size>> { 1 2 } member?
    [ "tuple-size must be 1 or 2" throw ] unless
    options equivalence-sigma>> [
        options equivalence-sigma>> (check-sigma) drop
        options periodic?>>
        [ "equivalence-sigma requires periodic?" throw ]
        unless
    ] when options ;

PRIVATE>

:: similarity-sigma ( options sigma -- options' )
    options clone sigma (check-sigma) >>sigma ;

:: similarity-tuple-size ( options r -- options' )
    r { 1 2 } member?
    [ "tuple-size must be 1 or 2" throw ] unless
    options clone r >>tuple-size ;

:: similarity-periodic ( options periodic? -- options' )
    options clone periodic? >>periodic? ;

:: similarity-equivalence-sigma ( options sigma/f -- options' )
    sigma/f [ sigma/f (check-sigma) drop ] when
    options clone sigma/f >>equivalence-sigma
    (check-options) ;

<PRIVATE

! --- the kernel ---
!
! Density of weighted points { cents weight }:
!   f(x) = sum_i (w_i / W) * phi_sigma(x - x_i)
! phi_sigma the Gaussian density of width sigma. The
! inner product of two such densities is a finite sum
! because Gaussian bumps multiply to a Gaussian:
!   <f, g> = 1/(2 sigma sqrt(pi)) *
!            sum_ij (w_i w_j / (W_f W_g)) * K(x_i - y_j)
!   K(d)   = exp(-d^2 / (4 sigma^2))
! The constant cancels in the cosine; the entropy
! keeps it. Periodic densities wrap phi around the
! octave circle, so K sums over octave images. Images
! past 8 sigma contribute under exp(-16) and are cut.

:: (gauss) ( d sigma -- x )
    d sq sigma sq 4 * / neg e^ ;

:: (periodic-kernel) ( d sigma -- x )
    sigma 8 * 600 + 1200 / floor >integer 1 + :> images
    images 2 * 1 + <iota>
    [ images - 1200 * d + sigma (gauss) ] map sum ;

:: (kernel) ( d options -- x )
    options periodic?>>
    [ d options sigma>> (periodic-kernel) ]
    [ d options sigma>> (gauss) ] if
    options equivalence-sigma>> [
        d options equivalence-sigma>> (gauss) *
    ] when ;

:: (check-points) ( points -- points )
    points empty?
    [ "density has no points" throw ] when
    points [ second dup number? [ 0 > ] [ drop f ] if ]
    all?
    [ "density weights must be positive" throw ] unless
    points ;

! The unnormalized kernel sum S = sum_ij w_i w_j K(d_ij).
:: (kernel-sum) ( points1 points2 options -- sum )
    points1 [| p1 |
        points2 [| p2 |
            p1 second p2 second *
            p1 first p2 first - options (kernel) *
        ] map sum
    ] map sum ;

PRIVATE>

! points-similarity: cosine similarity of two weighted
! point densities under options, in [0, 1]. Identical
! densities give 1; the value falls as sigma shrinks
! toward the discrete comparison and rises toward 1
! for everything as sigma grows.
:: points-similarity ( points1 points2 options -- cosine )
    options (check-options) drop
    points1 (check-points) drop
    points2 (check-points) drop
    points1 points2 options (kernel-sum)
    points1 points1 options (kernel-sum)
    points2 points2 options (kernel-sum) * sqrt /
    1 min ;

! points-entropy: Renyi-2 (collision) entropy of the
! density, in nats: -log <f, f> for the normalized
! density f. This is the entropy with a closed form;
! differential entropy has none and is not offered.
! The value depends on sigma and on the cents unit, so
! it compares densities only at the same options. With
! equivalence-sigma set the density lives on the
! circle-by-height cylinder and the second width
! enters the normalization the same way.
:: points-entropy ( points options -- nats )
    options (check-options) drop
    points (check-points) drop
    points [ second ] map sum :> total
    1 2 options sigma>> * pi sqrt * /
    options equivalence-sigma>> [
        1 2 options equivalence-sigma>> * pi sqrt * / *
    ] when
    points points options (kernel-sum) *
    total sq / log neg ;

<PRIVATE

! --- points from musical objects ---

! Aggregate { cents weight } points by exact cents, so
! repeated pitches and intervals enter the kernel sum
! once with their total weight. Sorted by cents.
:: (aggregate) ( points -- points' )
    H{ } clone :> counts
    points [| point |
        point first counts
        [ 0 or point second + ] change-at
    ] each
    counts >alist [ first ] sort-by >array ;

! r = 1 points of a sonority: pitch-class cents,
! weight 1 each. r = 2: the pair interval cents
! (quotient of the two class ratios), weight 1.
:: (sonority-points) ( sonority options -- points )
    sonority ratios>> :> ratios
    options tuple-size>> 1 = [
        ratios [ ratio-cents 1 2array ] map
    ] [
        ratios length <iota> [| i |
            ratios length <iota> [| j |
                i j < [
                    j ratios nth i ratios nth /
                    ratio-cents 1 2array
                ] [ f ] if
            ] map
        ] map concat sift
    ] if (aggregate) ;

! Sounding events with a pitched ratio; percussion
! events carry an instrument name and are excluded.
: (pitched-events) ( x -- events )
    >sounding [ second number? ] filter ;

! r = 1 points of a voice, staff or score: pitch cents
! weighted by sounding beats. Absolute cents, not
! pitch classes -- periodic? decides whether the
! octave wrap applies.
: (event-points) ( events -- points )
    [ dup second ratio-cents swap third 2array ] map
    (aggregate) ;

! Overlap in beats of two sounding events, 0 when they
! do not sound together.
:: (overlap) ( event1 event2 -- beats )
    event1 first event1 third + 
    event2 first event2 third + min
    event1 first event2 first max - 0 max ;

! r = 2 points of a voice, staff or score: interval
! cents of every pair of events that sound together,
! weighted by their overlap in beats. Melodic
! (successive) intervals are not included; that would
! be Milne's difference preprocessing, not offered.
:: (pair-points) ( events -- points )
    events length <iota> [| i |
        events length <iota> [| j |
            i j < [
                i events nth :> event1
                j events nth :> event2
                event1 event2 (overlap) :> beats
                beats 0 > [
                    event2 second event1 second /
                    ratio-cents abs beats 2array
                ] [ f ] if
            ] [ f ] if
        ] map
    ] map concat sift (aggregate) ;

:: (sounding-points) ( x options -- points )
    x (pitched-events) :> events
    options tuple-size>> 1 =
    [ events (event-points) ]
    [ events (pair-points) ] if ;

PRIVATE>

! density-points: the weighted cents points of a
! sonority, voice, staff, staff group or score under
! options (tuple-size chooses pitches or simultaneous
! interval pairs; see the file header for weights).
:: density-points ( x options -- points )
    options (check-options) drop
    {
        { [ x sonority? ] [ x options (sonority-points) ] }
        { [ x voice-part? ] [ x options (sounding-points) ] }
        { [ x staff? ] [ x options (sounding-points) ] }
        { [ x staff-group? ] [ x options (sounding-points) ] }
        { [ x score? ] [ x options (sounding-points) ] }
        [ "density-points needs a sonority, voice, staff or score"
          throw ]
    } cond ;

! music-similarity: cosine similarity of two musical
! objects (sonorities, voices, staves, scores; the two
! need not be the same kind) under options.
:: music-similarity ( x y options -- cosine )
    x options density-points
    y options density-points options points-similarity ;

! music-entropy: Renyi-2 entropy of one musical
! object's density under options, in nats.
:: music-entropy ( x options -- nats )
    x options density-points options points-entropy ;

! similarity-sweep: music-similarity at each sigma in
! sigmas, other options held, as an assoc sigma ->
! cosine. The honest way to report a similarity whose
! sigma has no calibration: show the curve.
:: similarity-sweep ( x y options sigmas -- assoc )
    sigmas [| sigma |
        sigma x y options sigma similarity-sigma
        music-similarity 2array
    ] map >hashtable ;

! candidate-similarity: r = 1 or r = 2 similarity of a
! develop candidate's voice to the original motive
! voice, under options. A melodic voice has no
! simultaneous pairs, so tuple-size 2 throws there --
! the density is empty, and that is the answer.
:: candidate-similarity ( original candidate options -- cosine )
    original candidate voice>> options music-similarity ;

! develop-similarity-rows: every develop candidate of
! voice against harmony, as rows { label penalty
! similarity }, sorted by similarity descending (ties
! by penalty). Beside develop-candidates' penalty
! ranking, this is the same candidates read as
! closeness of pitch content: rhythm variants and
! retrograde sit at 1 whatever their penalty, because
! the density drops order and rhythm.
:: develop-similarity-rows ( voice harmony options -- rows )
    voice harmony develop-candidates [| candidate |
        candidate label>>
        candidate candidate-penalty
        voice candidate options candidate-similarity
        3array
    ] map
    [ dup third neg swap second 2array ] sort-by ;
