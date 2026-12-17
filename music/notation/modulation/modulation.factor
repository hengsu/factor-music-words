! Factor Music Words -- enharmonic reinterpretation
! modulation, with the comma cost measured.
!
! Open Music Theory v2 (the chromatic modulation
! section) gives four roads to a distant key: borrowed
! pivot chords, common-tone (pivot pitch) modulation,
! dominant-seventh / augmented-sixth reinterpretation,
! and diminished-seventh reinterpretation. Three of
! the four rest on enharmonic identity: Ger+6 IS a
! dominant seventh, a diminished seventh IS four
! leading tones, A-flat IS G-sharp. In equal
! temperament the identity is exact and the modulation
! is free. In this system there is no enharmonic
! identity to rest on: a spelling resolved under one
! tonic anchor and table is a ratio, the respelling
! resolved under the new anchor is another ratio, and
! the quotient of the two is the price of the road.
! This vocabulary enumerates the roads between two
! keys and prices each one.
!
! The measurement. A path pairs spelled tones before
! (resolved under the from-key tonic anchor) with
! spelled tones after (the same pitch classes, respelt
! where the reinterpretation respells, resolved under
! the to-key tonic anchor), in a named tuning table.
! One tone is the pivot: its physical ratio is held,
! which fixes the otherwise free common factor between
! the two anchors (the after side is scaled so the
! pivot tone does not move). Each tone then carries
! its quotient after/before as an exact ratio, in
! cents, and decomposed as a power of the syntonic
! comma 81/80 plus a cents residual (comma-
! decomposition). The path summary keeps three
! figures apart, because they answer different
! questions: total-abs-cents is the movement a singer
! or string player must actually make, summed over
! tones; max-abs-cents is the worst single tone;
! net-ratio is the product of the quotients, the
! signed drift of the whole sonority. The net can be
! near zero while the movement is large (the German
! sixth to dominant seventh road in the triadic table
! moves two tones by about a comma in opposite
! directions and nets under two cents), so paths are
! ranked by total movement, then worst tone, never by
! the net alone. The laws the proposal asked for hold
! by construction and are tested: the inverse road's
! tone quotients are the reciprocals of the forward
! road's (the pivot is the same physical tone both
! ways), and concatenated roads multiply their net
! ratios (modulation-compose-cost).
!
! The roads enumerated by modulation-paths:
! pivot-chord (a triad diatonic to both keys with the
! same spelling, natural minor plus its harmonic V
! and vii diminished; the cost is pure re-anchoring,
! zero when the table places the chord the same way
! under both tonics), common-tone (one pitch class
! diatonic in the new key, spelled the same in the
! old key or respelt enharmonically from a borrowed
! degree spelling (flat-3, flat-6, flat-7, sharp-4)
! -- the Schumann Widmung road,
! A-flat heard as G-sharp; the tones priced are the
! common tone, held, and the implied new tonic, whose
! quotient is where the cost sits), german-sixth-
! dominant7 (Ger+6 of the old key read as V7 of the
! key a semitone up), dominant7-german-sixth (V7 read
! as Ger+6 of the key a semitone down), and
! diminished7 (vii diminished-7 read as vii
! diminished-7 of a key a minor third, tritone or
! major sixth away, respelling as the new leading
! tone demands). Spelling is part of the road: Ger+6
! in C reaches D-flat, whose dominant root is spelled
! A-flat like the German bass; spelled C-sharp the
! same pitch classes give no german road, because the
! dominant root would be G-sharp. Candidates whose
! spellings fall outside the tuning table (alter
! beyond +-2) are dropped, not thrown.
!
! Generation. reinterpreted-pitches sounds the after
! side under a disposition: "hold" keeps the before
! ratios under the after spelling (the deviation from
! the new table is then explicit in the pitches, the
! comma written into the score), "comma" moves each
! tone by the nearest whole syntonic comma power
! (comma-up / comma-down, repeated), "retune" takes
! the after ratios exactly (the movement is made, the
! new key is in tune), and "anchored" re-resolves the
! after spellings with the table re-anchored at the
! pivot tone, as accompaniment's anchored? and
! analysis score-retune/anchored do at a chord root.
! Anchoring re-voices the sonority around the pivot
! (a dominant seventh closes 4:5:6:7 in the septimal
! table, so its seventh tone need not move from the
! augmented-sixth spelling), but the after ideal here
! is tonic-anchored, so a residual against it usually
! remains, and anchoring can make a road worse; the
! report says which. In meantone, where intervals do
! not depend on the anchor, anchored is retune.
! modulation-report-of prices a disposition by its
! residuals against the after ideal. modulate-via
! appends the reinterpreted sonority and the new
! tonic triad (at the after ideal, joined at the
! pivot) to an accompaniment skeleton;
! modulation-skeleton and modulation-score build the
! three-chord demonstration (before, reinterpreted,
! new tonic) as skeleton and as a key-changing score.
!
! Limits: tonic-level roads only (no secondary
! dominant reinterpretation, though the same pricing
! would apply), pivot chords are triads (no pivot
! seventh chords), borrowed-pivot expansion is the
! harmonic-minor V/vii only, and the common-tone road
! prices the implied tonic, not a following chord.
USING: accessors arrays ascii assocs combinators
       continuations formatting kernel locals make math
       math.functions math.order math.parser
       music.notation
       music.notation.accompaniment
       music.notation.model music.notation.roman
       music.notation.tuning sequences sorting strings ;
IN: music.notation.modulation

! One paired tone of a reinterpretation: before and
! after pitches (the pivot tone's ratio is identical
! in both), quotient after/before as an exact ratio,
! its cents, and the comma decomposition of the
! quotient (nearest syntonic-comma power, residual
! cents left over).
TUPLE: modulation-tone before after quotient cents
       comma-exponent residual-cents ;

! One priced road between keys. kind is one of
! modulation-kinds, label the reading ("Ger+6 = V7",
! "I = IV", the common tone's degrees), from/to the
! key-signatures, tuning the table name, pivot the
! held before-pitch and pivot-index its place in
! tones, tones the modulation-tone sequence, and the
! summary figures of the header: net-ratio (product
! of quotients) with its cents and comma
! decomposition, max-abs-cents, total-abs-cents.
! anchor-scale is the factor the after side was scaled
! by to hold the pivot; generation joins the new
! tonic triad through it.
TUPLE: modulation-path kind label from to tuning
       pivot pivot-index tones net-ratio net-cents
       comma-exponent residual-cents max-abs-cents
       total-abs-cents anchor-scale ;

! A disposition sounded: the reinterpreted pitches,
! each tone's residual cents against the after ideal
! (sounding over ideal), and the worst/total residual.
TUPLE: modulation-report path disposition pitches
       residuals max-abs-cents total-abs-cents ;

: modulation-kinds ( -- seq )
    { "pivot-chord" "common-tone"
      "german-sixth-dominant7"
      "dominant7-german-sixth" "diminished7" } ;

: modulation-dispositions ( -- seq )
    { "hold" "comma" "retune" "anchored" } ;

! comma-decomposition: a ratio as the nearest power
! of the syntonic comma 81/80 (21.506 cents) plus a
! residual in cents, so 2048/2025 reads as one comma
! less 1.96 cents and 128/125 as two commas less 1.95.
:: comma-decomposition ( ratio -- exponent residual )
    ratio ratio-cents :> cents
    cents syntonic-comma ratio-cents / round >integer
    :> exponent
    exponent cents exponent syntonic-comma ratio-cents
    * - ;

! The total movement in syntonic-comma units, the
! unit comma placement is argued in.
:: modulation-total-comma-units ( path -- x )
    path total-abs-cents>>
    syntonic-comma ratio-cents / ;

! Concatenated roads multiply their net ratios; the
! cents add. (Movement does not compose so simply:
! it is summed per road, cancellations included in
! each road's own total.)
:: modulation-compose-cost ( paths -- ratio cents )
    paths [ net-ratio>> ] map product
    dup ratio-cents ;

<PRIVATE

! A candidate road before pricing: kind, label, the
! paired spellings as { step semi } sequences, and
! the pivot tone's index.
TUPLE: (candidate) kind label before after pivot-index ;

:: (check-key) ( key -- key )
    key tonic>> pitch?
    [ "modulation key needs a tonic pitch" throw ]
    unless
    key mode>> { "major" "minor" } member?
    [ "mode must be major or minor" throw ] unless
    key ;

:: (check-tuning) ( tuning -- tuning )
    tuning tuning-names member?
    [ "unknown tuning-name" throw ] unless tuning ;

:: (same-key?) ( a b -- ? )
    a tonic>> step>> b tonic>> step>> =
    a tonic>> semi>> 12 floored-mod
    b tonic>> semi>> 12 floored-mod = and
    a mode>> b mode>> = and ;

: (scale-semis) ( mode -- semis )
    "major" = { 0 2 4 5 7 9 11 } { 0 2 3 5 7 8 10 } ? ;

! Resolve a spelling under an anchor tonic and table.
:: (resolve) ( spelling anchor table -- pitch )
    anchor [ table [
        spelling first spelling second spelled
    ] with-tuning ] with-tonic ;

:: (spelling-pc) ( spelling -- pc )
    spelling first 7 floored-mod
    spelling second 12 floored-mod 2array ;

:: (pitch-pc) ( pitch -- pc )
    pitch step>> pitch semi>> 2array (spelling-pc) ;

:: (make-tone) ( before after -- tone )
    after ratio>> before ratio>> / :> quotient
    quotient comma-decomposition
    :> residual :> exponent
    before after quotient quotient ratio-cents
    exponent residual modulation-tone boa ;

! Price a candidate: resolve both sides, scale the
! after side so the pivot tone holds its ratio, and
! summarize. A spelling outside the table drops the
! candidate (f), it does not throw: enumeration over
! distant keys routinely proposes double flats the
! table does not cover.
:: (candidate>path*) ( candidate from to tuning
                       -- path )
    tuning tuning-by-name :> table
    candidate before>>
    [ from tonic>> table (resolve) ] map :> before
    candidate after>>
    [ to tonic>> table (resolve) ] map :> after-raw
    candidate pivot-index>> :> pivot-index
    pivot-index before nth ratio>>
    pivot-index after-raw nth ratio>> / :> scale
    after-raw [| p |
        p step>> p semi>>
        p ratio>> scale * pitch boa
    ] map :> after
    before after [ (make-tone) ] 2map :> tones
    tones [ quotient>> ] map product :> net
    net comma-decomposition :> residual :> exponent
    tones [ cents>> abs ] map :> movements
    candidate kind>> candidate label>> from to tuning
    pivot-index before nth pivot-index tones
    net net ratio-cents exponent residual
    movements supremum movements sum scale
    modulation-path boa ;

:: (candidate>path) ( candidate from to tuning
                      -- path/f )
    [ candidate from to tuning (candidate>path*) ]
    [ drop f ] recover ;

:: (candidates>paths) ( candidates from to tuning
                        -- paths )
    candidates
    [ from to tuning (candidate>path) ] map sift ;

! Spellings of a chord shape: root spelling plus
! { dstep dsemi } offsets, the accompaniment quality
! offsets written out for the shapes used here.
:: (shape-spellings) ( root offsets -- spellings )
    offsets [| offset |
        root first offset first +
        root second offset second + 2array
    ] map ;

CONSTANT: (german-offsets)
    { { 0 0 } { 2 4 } { 4 7 } { 5 10 } }
CONSTANT: (dominant7-offsets)
    { { 0 0 } { 2 4 } { 4 7 } { 6 10 } }
CONSTANT: (diminished7-offsets)
    { { 0 0 } { 2 3 } { 4 6 } { 6 9 } }

! Tonic pitch-class distance, to minus from, mod 12.
:: (tonic-distance) ( from to -- n )
    to tonic>> semi>> from tonic>> semi>> -
    12 floored-mod ;

! The spelled pitch class of a degree of a key:
! degree 0..6 from the tonic letter, dsemi from the
! tonic, both absolute (not modded).
:: (degree-pc) ( key degree dsemi -- pc )
    key tonic>> step>> degree + 7 floored-mod
    key tonic>> semi>> dsemi + 12 floored-mod 2array ;

PRIVATE>

<PRIVATE

! Ger+6 of from read as V7 of to: the German bass
! (flat-6, below the tonic) must be spelled as the
! dominant root of to, a semitone up.
:: (german-candidate) ( from to -- candidate/f )
    from tonic>> step>> 2 -
    from tonic>> semi>> 4 - 2array :> root
    from to (tonic-distance) 1 =
    root (spelling-pc) to 4 7 (degree-pc) = and [
        "german-sixth-dominant7" "Ger+6 = V7"
        root (german-offsets) (shape-spellings)
        root (dominant7-offsets) (shape-spellings)
        0 (candidate) boa
    ] [ f ] if ;

! V7 of from read as Ger+6 of to: the dominant root
! (below the tonic) must be spelled as flat-6 of to,
! a semitone down.
:: (dominant7-candidate) ( from to -- candidate/f )
    from tonic>> step>> 3 -
    from tonic>> semi>> 5 - 2array :> root
    from to (tonic-distance) 11 =
    root (spelling-pc) to 5 8 (degree-pc) = and [
        "dominant7-german-sixth" "V7 = Ger+6"
        root (dominant7-offsets) (shape-spellings)
        root (german-offsets) (shape-spellings)
        0 (candidate) boa
    ] [ f ] if ;

! The after spelling paired to a before spelling:
! same semi (enharmonic identity of pitch class),
! the after chord's spelling at that semi.
:: (paired-spelling) ( before after-spellings
                        -- spelling/f )
    after-spellings
    [ second 12 floored-mod
      before second 12 floored-mod = ] find nip :> found
    found [
        before second found second - 12 /i :> octaves
        found first octaves 7 * +
        before second 2array
    ] [ f ] if ;

! Pivot for the diminished road: the first tone whose
! spelling survives the respelling, so the inverse
! road holds the same physical tone and the quotients
! reciprocate exactly.
:: (diminished-pivot) ( before after -- index )
    before [| spelling |
        spelling (spelling-pc) after
        [ (spelling-pc) ] map member?
    ] find drop [ 0 ] unless* ;

! vii diminished-7 of from read as vii diminished-7
! of to, a minor third / tritone / major sixth away:
! every tone is a candidate leading tone, respelling
! follows the new key.
:: (diminished-candidate) ( from to -- candidate/f )
    from to (tonic-distance) { 3 6 9 } member? [
        from tonic>> step>> 1 -
        from tonic>> semi>> 1 - 2array
        (diminished7-offsets) (shape-spellings)
        :> before
        to tonic>> step>> 1 -
        to tonic>> semi>> 1 - 2array
        (diminished7-offsets) (shape-spellings)
        :> after-shape
        before [ after-shape (paired-spelling) ] map
        :> after
        after [ ] all? [
            "diminished7" "vii°7 = vii°7" before after
            before after (diminished-pivot)
            (candidate) boa
        ] [ f ] if
    ] [ f ] if ;

! --- pivot-chord candidates ---

CONSTANT: (numerals)
    { "I" "II" "III" "IV" "V" "VI" "VII" }

! Roman label of a triad from its degree and the
! third/fifth sizes: case by the third, ° / + by the
! fifth.
:: (triad-label) ( degree third fifth -- string )
    degree (numerals) nth :> numeral
    third 3 = [ numeral >lower ] [ numeral ] if
    fifth 6 = [ "°" append ] when
    fifth 8 = [ "+" append ] when ;

! One diatonic triad as { label spellings }: degrees
! d, d+2, d+4 stacked in thirds above the tonic.
:: (diatonic-triad) ( key degree -- triad )
    key mode>> (scale-semis) :> scale
    { 0 2 4 } [| offset |
        degree offset + :> d
        key tonic>> step>> d +
        key tonic>> semi>> d 7 mod scale nth +
        d 7 /i 12 * + 2array
    ] map :> spellings
    degree
    spellings second second spellings first second -
    spellings third second spellings first second -
    (triad-label) spellings 2array ;

! The harmonic-minor triads natural minor lacks: V
! (raised leading tone as third) and vii diminished
! (the leading tone as root), spelled in thirds.
:: (harmonic-triads) ( key -- triads )
    key tonic>> step>> :> step
    key tonic>> semi>> :> semi
    {
        { "V" { { 4 7 } { 6 11 } { 8 14 } } }
        { "vii°" { { 6 11 } { 8 14 } { 10 17 } } }
    } [| row |
        row first
        row second [| offset |
            step offset first + semi offset second +
            2array
        ] map 2array
    ] map ;

:: (key-triads) ( key -- triads )
    7 <iota> [ key swap (diatonic-triad) ] map
    key mode>> "minor" =
    [ key (harmonic-triads) append ] when ;

:: (triad-pcs) ( triad -- pcs )
    triad second [ (spelling-pc) ] map sort ;

! A triad spelled identically in both keys, root
! spelling included: the same sonority, re-anchored.
:: (pivot-candidates) ( from to -- candidates )
    from (key-triads) [| from-triad |
        to (key-triads) [| to-triad |
            from-triad (triad-pcs) to-triad (triad-pcs) =
            from-triad second first (spelling-pc)
            to-triad second first (spelling-pc) = and
        ] filter [| to-triad |
            "pivot-chord"
            from-triad first " = " append
            to-triad first append
            from-triad second from-triad second
            0 (candidate) boa
        ] map
    ] map concat ;

PRIVATE>

<PRIVATE

! --- common-tone candidates ---

CONSTANT: (letters) { "C" "D" "E" "F" "G" "A" "B" }

:: (spelling-name) ( spelling -- string )
    spelling first 7 floored-mod (letters) nth
    spelling second spelling first natural-semi -
    :> alter
    {
        { [ alter -2 = ] [ "♭♭" ] }
        { [ alter -1 = ] [ "♭" ] }
        { [ alter 1 = ] [ "♯" ] }
        { [ alter 2 = ] [ "♯♯" ] }
        [ "" ]
    } cond append ;

! A degree of key spelled in the octave band above
! the from tonic: the common tone's register.
:: (degree-spelling) ( key degree from -- spelling )
    key mode>> (scale-semis) degree swap nth
    key tonic>> semi>> + from tonic>> semi>> -
    12 floored-mod from tonic>> semi>> + :> semi
    { -2 -1 0 1 2 } [| octaves |
        key tonic>> step>> degree + octaves 7 * +
    ] map [| step |
        semi step natural-semi - abs 2 <=
    ] find nip semi 2array ;

! The degree of key a spelled pitch class is, or f.
:: (degree-of-pc) ( key pc -- degree/f )
    7 <iota> [| degree |
        key degree
        key mode>> (scale-semis) degree swap nth
        (degree-pc) pc =
    ] find nip ;

! Is a spelling a borrowed or secondary degree of
! from -- flat-3, flat-6, flat-7 from the parallel
! minor, sharp-4 the secondary leading tone? Those
! are the chromatic spellings a common tone is
! respelt from in practice (flat-6 to sharp-5 in the
! Widmung road); respelling every degree enharmonic-
! ally would flood the enumeration with B-sharp roads
! nobody takes.
:: (neighbour-spelling?) ( from spelling -- ? )
    spelling first from tonic>> step>> -
    7 floored-mod :> dstep
    dstep natural-semis nth :> natural
    spelling second from tonic>> semi>> -
    12 floored-mod natural - :> diff
    diff 6 > [ diff 12 - ] [
        diff -6 < [ diff 12 + ] [ diff ] if
    ] if :> alter
    dstep alter 2array
    { { 2 -1 } { 5 -1 } { 6 -1 } { 3 1 } } member? ;

! Degree label of a spelling against the major scale
! of from: "6", "♭6", "♯4".
:: (major-degree-label) ( from spelling -- string )
    spelling first from tonic>> step>> -
    7 floored-mod :> dstep
    dstep natural-semis nth :> natural
    spelling second from tonic>> semi>> -
    12 floored-mod natural - :> diff
    diff 6 > [ diff 12 - ] [
        diff -6 < [ diff 12 + ] [ diff ] if
    ] if :> alter
    alter -1 = "♭" alter 1 = "♯" "" ? ?
    dstep 1 + number>string append ;

! The implied new tonic below the common tone,
! spelled as the to tonic: the second priced tone of
! a common-tone road.
:: (implied-tonic) ( to common -- spelling )
    common second to tonic>> semi>> -
    12 floored-mod :> above
    common second above - :> semi
    to tonic>> step>>
    semi to tonic>> semi>> - 12 /i 7 * +
    semi 2array ;

:: (common-candidate) ( from to degree before after
                         -- candidate )
    "common-tone"
    [ "共通音 " % before (spelling-name) %
      before after = [ ] [
          "→" % after (spelling-name) %
      ] if
      "（" % from before (major-degree-label) %
      " = " % degree 1 + number>string % "）" %
    ] "" make
    before to after (implied-tonic) 2array
    after to after (implied-tonic) 2array
    0 (candidate) boa ;

! One pitch class diatonic in to, held while the key
! changes around it: spelled the same in from when it
! is diatonic there too, or respelt from a chromatic
! neighbour spelling (A-flat to G-sharp).
:: (common-candidates) ( from to -- candidates )
    7 <iota> [| degree |
        to degree from (degree-spelling) :> after
        { }
        after from after (spelling-pc) (degree-of-pc)
        [ suffix ] [ drop ] if
        { -1 1 } [| shift |
            after first shift + after second 2array
            :> before
            before from before (neighbour-spelling?)
            [ suffix ] [ drop ] if
        ] each
        [| before | from to degree before after
          (common-candidate) ] map
    ] map concat ;

! --- enumeration ---

:: (path-key) ( path -- key )
    path kind>> path label>>
    path tones>> [ before>> (pitch-pc) ] map
    path tones>> [ after>> (pitch-pc) ] map
    4array ;

:: (dedupe-paths) ( paths -- paths' )
    paths { } [| kept path |
        path (path-key) kept [ (path-key) ] map member?
        [ kept ] [ kept path suffix ] if
    ] reduce ;

:: (sort-paths) ( paths -- paths' )
    paths [| path |
        path total-abs-cents>> path max-abs-cents>>
        path kind>> path label>> 4array
    ] sort-by ;

PRIVATE>

! german-sixth-modulation: the Ger+6 = V7 road from
! from to to (a semitone up, bass spelled as the new
! dominant root), priced in tuning, or f when the
! spelling or distance does not make the road.
:: german-sixth-modulation ( from to tuning -- path/f )
    from (check-key) drop to (check-key) drop
    tuning (check-tuning) drop
    from to (german-candidate)
    [ 1array from to tuning (candidates>paths)
      dup empty? [ drop f ] [ first ] if
    ] [ f ] if* ;

! dominant7-modulation: the V7 = Ger+6 road a
! semitone down, or f.
:: dominant7-modulation ( from to tuning -- path/f )
    from (check-key) drop to (check-key) drop
    tuning (check-tuning) drop
    from to (dominant7-candidate)
    [ 1array from to tuning (candidates>paths)
      dup empty? [ drop f ] [ first ] if
    ] [ f ] if* ;

! diminished7-modulation: the vii diminished-7 road
! to a key a minor third, tritone or major sixth
! away, or f.
:: diminished7-modulation ( from to tuning -- path/f )
    from (check-key) drop to (check-key) drop
    tuning (check-tuning) drop
    from to (diminished-candidate)
    [ 1array from to tuning (candidates>paths)
      dup empty? [ drop f ] [ first ] if
    ] [ f ] if* ;

! pivot-chord-modulations: every triad spelled the
! same in both keys, priced by re-anchoring alone,
! cheapest movement first.
:: pivot-chord-modulations ( from to tuning -- paths )
    from (check-key) drop to (check-key) drop
    tuning (check-tuning) drop
    from to (same-key?) [ { } ] [
        from to (pivot-candidates)
        from to tuning (candidates>paths)
        (dedupe-paths) (sort-paths)
    ] if ;

! common-tone-modulations: every common-tone road,
! exact spelling and enharmonic respelling, cheapest
! movement first.
:: common-tone-modulations ( from to tuning -- paths )
    from (check-key) drop to (check-key) drop
    tuning (check-tuning) drop
    from to (same-key?) [ { } ] [
        from to (common-candidates)
        from to tuning (candidates>paths)
        (dedupe-paths) (sort-paths)
    ] if ;

! modulation-paths: every road this vocabulary knows
! between the keys, priced in the named tuning table
! and ranked by total movement (then worst tone).
! The same key has no roads: an empty sequence, not
! a list of zero-cost identities.
:: modulation-paths ( from to tuning -- paths )
    from (check-key) drop to (check-key) drop
    tuning (check-tuning) drop
    from to (same-key?) [ { } ] [
        from to (pivot-candidates)
        from to (common-candidates) append
        from to (german-candidate) [ suffix ] when*
        from to (dominant7-candidate) [ suffix ] when*
        from to (diminished-candidate) [ suffix ] when*
        from to tuning (candidates>paths)
        (dedupe-paths) (sort-paths)
    ] if ;

! cheapest-modulation-path: the least-movement road,
! or f when there is none.
:: cheapest-modulation-path ( from to tuning -- path/f )
    from to tuning modulation-paths
    dup empty? [ drop f ] [ first ] if ;

<PRIVATE

! --- generation ---

:: (check-disposition) ( disposition -- disposition )
    disposition modulation-dispositions member?
    [ "unknown modulation disposition" throw ] unless
    disposition ;

! The after spelling at a chosen ratio.
:: (pitch-at) ( p ratio -- pitch' )
    p step>> p semi>> ratio pitch boa ;

! Anchored sounding: after spellings resolved with
! the table re-anchored at the pivot tone (its ratio
! preserved), the accompaniment anchored? mechanism
! at the pivot instead of a chord root.
:: (anchored-pitches) ( path -- pitches )
    path pivot>> :> pivot
    path tuning>> tuning-by-name :> table
    path tones>> [| tone |
        tone after>> step>> tone after>> semi>>
        2array pivot table (resolve)
    ] map ;

PRIVATE>

! reinterpreted-pitches: the after side sounded under
! a disposition (see the header): "hold" the before
! ratios under the after spelling, "comma" each tone
! moved by the nearest syntonic-comma power, "retune"
! the after ideal exactly, "anchored" the table
! re-anchored at the pivot tone.
:: reinterpreted-pitches ( path disposition -- pitches )
    disposition (check-disposition) drop
    {
        { [ disposition "hold" = ]
          [ path tones>> [| tone |
                tone after>> tone before>> ratio>>
                (pitch-at)
            ] map ] }
        { [ disposition "comma" = ]
          [ path tones>> [| tone |
                tone after>>
                tone before>> ratio>>
                syntonic-comma tone comma-exponent>> ^
                * (pitch-at)
            ] map ] }
        { [ disposition "retune" = ]
          [ path tones>> [ after>> ] map ] }
        [ path (anchored-pitches) ]
    } cond ;

! modulation-report-of: a disposition priced by its
! residuals against the after ideal, tone by tone.
:: modulation-report-of ( path disposition -- report )
    path disposition reinterpreted-pitches :> pitches
    pitches path tones>> [| pitch tone |
        pitch ratio>> tone after>> ratio>> /
        ratio-cents
    ] 2map :> residuals
    path disposition pitches residuals
    residuals [ abs ] map supremum
    residuals [ abs ] map sum
    modulation-report boa ;

<PRIVATE

! The new tonic triad at the after ideal: degrees
! 1, 3, 5 of to, tonic below the pivot tone, ratios
! joined to the pivot through the path anchor-scale.
:: (tonic-triad) ( path -- pitches )
    path to>> :> to
    path tuning>> tuning-by-name :> table
    path pivot>> semi>> to tonic>> semi>> -
    12 floored-mod :> above
    to tonic>> step>>
    path pivot>> semi>> above - to tonic>> semi>> -
    12 /i 7 * + :> step
    path pivot>> semi>> above - :> semi
    to mode>> (scale-semis) :> scale
    { 0 2 4 } [| degree |
        step degree + semi scale degree swap nth +
        2array to tonic>> table (resolve)
        dup ratio>> path anchor-scale>> * (pitch-at)
    ] map ;

PRIVATE>

! modulate-via: append the reinterpreted sonority
! (sounded under disposition) and the new tonic triad
! to a skeleton, each beats long, and report the
! disposition residuals. The skeleton before the
! append is the old key's music; the report is the
! price still audible at the join.
:: modulate-via ( skeleton path disposition beats
                  -- skeleton' report )
    beats dup number? [ 0 > ] [ drop f ] if
    [ "modulation beats must be positive" throw ]
    unless
    path disposition modulation-report-of :> report
    skeleton
    report pitches>> beats explicit-chord suffix
    path (tonic-triad) beats explicit-chord suffix
    report ;

! modulation-skeleton: the three-chord demonstration
! as a skeleton -- before sonority, reinterpreted
! sonority under disposition, new tonic triad, four
! beats each. For a common-tone road the sonorities
! are the common tone with the implied tonic.
:: modulation-skeleton ( path disposition -- skeleton )
    path tones>> [ before>> ] map 4 explicit-chord
    1array path disposition 4 modulate-via drop ;

! modulation-score: the demonstration as a score in
! the from key with a key change at the
! reinterpreted bar, block chords on one staff,
! carrying the path tuning-name. The report rides
! along: what the join costs under disposition.
:: modulation-score ( path disposition -- score report )
    path disposition modulation-report-of :> report
    path disposition modulation-skeleton
    <accompaniment-options> { 4 4 } accompaniment-meter
    block-chord-voice
    1 path to>> tonic>> path to>> mode>> key-change-at
    1array bass-staff 1array <score>
    path from>> tonic>> >>tonic
    path from>> mode>> >>mode
    path tuning>> >>tuning-name
    { 4 4 } >>time
    path label>> score-title report ;

<PRIVATE

! --- summary ---

! Exact ratio for display; meantone quotients are
! exact but enormous (powers of the rational fifth),
! so the summary abbreviates those -- the tuple
! keeps the exact value.
:: (ratio-string) ( ratio -- string )
    ratio numerator abs 1000000000 >
    ratio denominator 1000000000 > or
    [ "大きな有理数" ] [
        ratio denominator 1 =
        [ ratio numerator number>string ]
        [ ratio numerator number>string "/" append
          ratio denominator number>string append ] if
    ] if ;

:: (cents-string) ( cents -- string )
    cents >float "%+.1f" sprintf ;

:: (tone-string) ( tone -- string )
    [ tone before>> step>> tone before>> semi>>
      2array (spelling-name) %
      tone before>> (pitch-pc)
      tone after>> (pitch-pc) = [ ] [
          "→" %
          tone after>> step>> tone after>> semi>>
          2array (spelling-name) %
      ] if
      " " % tone cents>> (cents-string) %
    ] "" make ;

PRIVATE>

! modulation-summary: one Japanese line for notebook
! prose: the road, keys, table, total movement in
! cents and comma units, worst tone, net quotient
! with its comma decomposition, and every tone's
! movement.
:: modulation-summary ( path -- string )
    [ path label>> % "（" %
      path from>> roman-key-name % "→" %
      path to>> roman-key-name % ", " %
      path tuning>> % "）総移動 " %
      path total-abs-cents>> >float "%.1f" sprintf %
      "セント（" %
      path modulation-total-comma-units >float
      "%.2f" sprintf % "コンマ）、最大 " %
      path max-abs-cents>> >float "%.1f" sprintf %
      "、純商 " % path net-ratio>> (ratio-string) %
      "（" % path net-cents>> (cents-string) %
      "セント = " %
      path comma-exponent>> number>string %
      "コンマ " %
      path residual-cents>> (cents-string) % "残差）: " %
      path tones>> [ (tone-string) ] map "、" join %
    ] "" make ;

! modulation-paths-summary: the ranked roads, one
! line each.
: modulation-paths-summary ( paths -- string )
    [ modulation-summary ] map "\n" join ;
