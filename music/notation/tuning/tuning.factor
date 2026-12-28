! Factor Music Words -- tuning tables and tonic context.
!
! A tuning table maps a scale degree { dstep mod 7, dsemi mod 12 }
! (relative to the tonic) to a ratio within the octave. The same
! table serves under any tonic. Triadic and fifth-chain differ
! only in where the syntonic comma 81/80 is placed: triadic puts
! D at 10/9 and A at 5/3, fifth-chain puts D at 9/8 and A at
! 27/16; both keep D-A a perfect fifth. Septimal keeps the
! triadic naturals and gives the altered degrees their 7-limit
! ratios. Meantone is quarter-comma meantone with the irrational
! fifth 5^(1/4) replaced by a rational approximation, so every
! ratio stays exact; see meantone-fifth below. Equal is
! 12-tone equal temperament, each degree 2^(k/12) replaced by
! a rational approximation, for performing music written in
! equal temperament as written; see equal-semitone-ratios.
!
! Pitch words call spelled, which resolves the ratio from the
! dynamic context (current-tonic, current-tuning). Re-executing an
! authoring quotation under another context re-voices it; resolved
! pitches in the model carry exact ratios and need no context.
!
! Microtonal spellings (alter a multiple of 1/2, e.g. C
! half-sharp, semi = natural + 1/2) resolve as the spelled
! natural ratio times quarter-tone-factor^(2*alter): the
! natural comes from the table under the current context, the
! quarter-tone step is the fixed rational approximation below.
! The tonic itself must keep an integer semi; a microtonal
! tonic is not a table anchor.
USING: accessors arrays assocs combinators kernel locals math
       math.functions music.notation.model namespaces sequences ;
IN: music.notation.tuning

! Rational quarter-tone factor: 35/34 = 50.184 cents, +0.184
! cents from the 50-cent equal quarter tone 2^(1/24). It is
! the closest superparticular ratio (n+1)/n to 2^(1/24)
! (34/33 is 51.68 cents, 36/35 is 48.77); the septimal
! quarter tone 36/35 has the lower prime limit but a 6.7x
! larger error, and 49/48 (35.70 cents) is not a quarter
! tone at all. Squared it is 1225/1156 = 100.37 cents.
CONSTANT: quarter-tone-factor 35/34

<PRIVATE

CONSTANT: chromatic-semitone 25/24

! Ratio of a degree before octave placement: natural degree ratio
! times the chromatic semitone per unit of alter.
:: (degree-ratio) ( naturals dstep alter -- ratio )
    dstep naturals nth chromatic-semitone alter ^ * ;

! Place a ratio into the octave band named by dsemi mod 12, so
! e.g. B# (dsemi 12) lands at 125/128 in the table and spelled
! multiplies by 2^1, while Cb lands at 48/25 with 2^-1.
:: (place-in-octave) ( ratio dsemi-mod -- ratio' )
    dsemi-mod 100 * ratio ratio-cents - 1200 / round >integer
    2 swap ^ ratio * ;

:: (build-entry) ( naturals dstep alter -- ratio degree )
    dstep natural-semis nth alter + 12 floored-mod :> dsemi-mod
    naturals dstep alter (degree-ratio) dsemi-mod (place-in-octave)
    dstep dsemi-mod 2array ;

:: (build-tuning) ( naturals overrides -- assoc )
    H{ } clone :> table
    7 <iota> [| dstep |
        { -2 -1 0 1 2 } [| alter |
            naturals dstep alter (build-entry) table set-at
        ] each
    ] each
    table overrides assoc-union ;

! Entries where the harmonic choice is not natural x 25/24:
! Db is the minor second 16/15, F# the leading tone 45/32,
! Gb its comma-apart enharmonic 64/45, Ab the minor sixth 8/5.
CONSTANT: common-overrides
    H{ { { 1 1 } 16/15 } { { 3 6 } 45/32 }
       { { 4 6 } 64/45 } { { 5 8 } 8/5 } }

PRIVATE>

! triadic: Bb is the harmonic seventh 7/4.
:: triadic-tuning ( -- assoc )
    common-overrides clone :> overrides
    7/4 { 6 10 } overrides set-at
    { 1 10/9 5/4 4/3 3/2 5/3 15/8 } overrides (build-tuning) ;

: fifth-chain-tuning ( -- assoc )
    { 1 9/8 5/4 4/3 3/2 27/16 15/8 } common-overrides
    (build-tuning) ;

! septimal: triadic naturals, 7-limit altered degrees. The
! tonic dominant seventh closes exactly as 4:5:6:7 (Bb 7/4),
! the tonic minor triad is the septimal subminor 1 : 7/6 : 3/2
! (Eb 7/6, 266.87 cents, in place of 6/5), and the tritone
! pair is 7/5 / 10/7 (582.51 / 617.49 cents, product 2) in
! place of 45/32 / 64/45. Db and Ab keep the common 16/15 and
! 8/5, so the flat-side major triads (Db-F-Ab, F-Ab-C) still
! close exactly. The anchor is the tonic: the harmonic
! seventh appears only above the tonic, so a dominant seventh
! built on the dominant degree keeps the table's Bb-equivalent
! spelling at its triadic ratio, not 7/4 above that root.
:: septimal-tuning ( -- assoc )
    common-overrides clone :> overrides
    7/6 { 2 3 } overrides set-at
    7/5 { 3 6 } overrides set-at
    10/7 { 4 6 } overrides set-at
    7/4 { 6 10 } overrides set-at
    { 1 10/9 5/4 4/3 3/2 5/3 15/8 } overrides (build-tuning) ;

! Quarter-comma meantone fifth, rationally approximated.
! The true fifth 5^(1/4) is 696.578428 cents; 643/430 is
! 696.578493 cents, +0.000065 cents, the best approximation
! with denominator under 1000 (the next convergent needs a
! far larger denominator). Every meantone degree is a power
! of this fifth, so a degree q fifths from the tonic carries
! q times that error: the natural scale (q -1..5) is within
! 0.0004 cents of true meantone, and even the extreme
! spellings the table covers (q -15..19) within 0.0013
! cents. The major third E is meantone-fifth^4/4, a hair
! above the pure 5/4 it tempers toward, by 0.00026 cents.
CONSTANT: meantone-fifth 643/430

<PRIVATE

! Fifths from the tonic for each natural degree C D E F G A B;
! each sharp adds 7 fifths, each flat subtracts 7.
CONSTANT: natural-fifths { 0 2 4 -1 1 3 5 }

:: (meantone-entry) ( dstep alter -- ratio degree )
    dstep natural-semis nth alter + 12 floored-mod :> dsemi-mod
    meantone-fifth dstep natural-fifths nth alter 7 * + ^
    dsemi-mod (place-in-octave)
    dstep dsemi-mod 2array ;

PRIVATE>

! meantone: quarter-comma meantone by fifth powers. The
! wolf fifth sits where the chain of fifths is cut, between
! G# (8 fifths up, 772.63 cents) and Eb (3 fifths down,
! 310.26 cents): G# up to Eb is 737.64 cents, 35.68 cents
! wide of just, and Eb up to G# is a 427.37-cent major
! third. Spellings beyond the cut (alter outside -2..2)
! throw, as in every table here.
:: meantone-tuning ( -- assoc )
    H{ } clone :> table
    7 <iota> [| dstep |
        { -2 -1 0 1 2 } [| alter |
            dstep alter (meantone-entry) table set-at
        ] each
    ] each
    table ;

! 12-tone equal temperament, rationally approximated degree
! by degree: entry k is the best rational approximation of
! 2^(k/12) with denominator at most 2000. Errors in cents,
! k = 0..11: 0, -0.000292, -0.000184, +0.000117, -0.000570,
! -0.000644, -0.000446, -0.000091, -0.000405, -0.000117,
! +0.000184, -0.000063; the largest is 0.000644 cents, far
! below audibility and below the MIDI pitch-bend resolution
! this system emits. Per-degree approximations (rather than
! powers of one approximated semitone) keep numerators and
! denominators four digits at most; the price is that an
! interval's ratio depends on where it sits only through
! these sub-thousandth-cent errors. The ratio depends on
! dsemi mod 12 alone, never on dstep, so enharmonic
! spellings (F# and Gb, B# and the C above) are exactly
! equal, as equal temperament requires. The octave is
! exact: degree 0 is 1 and spelled multiplies by 2.
CONSTANT: equal-semitone-ratios
    { 1 1657/1564 1769/1576 1785/1501 635/504 2659/1992
      1393/985 2655/1772 2797/1762 3002/1785 3152/1769
      2943/1559 }

<PRIVATE

:: (equal-entry) ( dstep alter -- ratio degree )
    dstep natural-semis nth alter + 12 floored-mod :> dsemi-mod
    dsemi-mod equal-semitone-ratios nth
    dstep dsemi-mod 2array ;

PRIVATE>

! equal: 12-tone equal temperament for performing music
! written in it as written (the modern piano repertoire,
! for instance), where a just table would re-voice the
! piece instead of reproducing it. Quarter-tone spellings
! still resolve through quarter-tone-factor (50.184 cents)
! on the natural, not through an exact 50-cent step; that
! mechanism is shared by every table.
:: equal-tuning ( -- assoc )
    H{ } clone :> table
    7 <iota> [| dstep |
        { -2 -1 0 1 2 } [| alter |
            dstep alter (equal-entry) table set-at
        ] each
    ] each
    table ;

! --- table registry ---

! The tuning tables by the name a score header records.
! Emit and the MIDI projection resolve tuning-name through
! here, so a new table is one entry in this assoc.
: tuning-tables ( -- assoc )
    H{
        { "triadic" [ triadic-tuning ] }
        { "fifth-chain" [ fifth-chain-tuning ] }
        { "septimal" [ septimal-tuning ] }
        { "meantone" [ meantone-tuning ] }
        { "equal" [ equal-tuning ] }
    } ;

: tuning-names ( -- seq ) tuning-tables keys ;

:: tuning-by-name ( name -- assoc )
    name tuning-tables at
    dup [ "unknown tuning-name" throw ] unless
    call( -- assoc ) ;

! --- dynamic context ---

SYMBOL: current-tonic
SYMBOL: current-tuning

! Default context: C tonic, triadic tuning. Set once at load;
! with-tonic / with-tuning scope changes.
current-tonic [ 28 0 1 pitch boa ] initialize
current-tuning [ triadic-tuning ] initialize

: with-tonic ( pitch quot -- ) current-tonic swap with-variable ; inline
: with-tuning ( assoc quot -- ) current-tuning swap with-variable ; inline

<PRIVATE

! Table ratio for a spelling, relative to the tonic, before the
! tonic's own ratio is applied. Throws on a degree the table
! does not cover (alter outside -2..2). A half-integer alter
! (quarter-tone spelling) resolves as the natural's table
! ratio times quarter-tone-factor^(2*alter), so C half-sharp
! is 35/34 and C three-quarter-sharp is (35/34)^3 under a C
! tonic; other fractions are not spellings this model knows.
DEFER: (table-ratio)

:: (table-ratio) ( step semi -- ratio )
    semi step natural-semi - :> alter
    alter integer? [
        current-tonic get :> tonic
        step tonic step>> - 7 floored-mod :> dstep
        semi tonic semi>> - :> dsemi
        dstep dsemi 12 floored-mod 2array current-tuning get at
        dup [ "degree not in tuning table" throw ] unless
        dsemi dsemi 12 floored-mod - 12 /i 2 swap ^ *
    ] [
        alter 2 * :> exponent
        exponent integer? [
            step step natural-semi (table-ratio)
            quarter-tone-factor exponent ^ *
        ] [
            "alter is not a multiple of 1/2" throw
        ] if
    ] if ;

PRIVATE>

! with-tonic is also the anchor-shift mechanism: executing
! an authoring quotation under another tonic re-anchors the
! table there, so a dominant seventh written under a dominant
! anchor closes as 4:5:6:7 in the septimal table even though
! the same spelling under the home tonic does not. The
! anchor pitch's own ratio is preserved, so the shifted
! passage joins the home ratios at the anchor note itself.
!
! spelled: build a pitch from spelling coordinates, resolving the
! ratio in the current tonic/tuning context.
:: spelled ( step semi -- pitch )
    step semi step semi (table-ratio)
    current-tonic get ratio>> * pitch boa ;

! sharp/flat are not constant-interval transpositions: the factor
! comes from the tuning table (C->C# is 25/24, F->F# is 135/128),
! and any deviation from the table is preserved. On a
! quarter-tone spelling the same rule gives sharp(C half-sharp)
! = C three-quarter-sharp exactly (both are natural times a
! power of quarter-tone-factor), while sharp(C#) lands on the
! same spelling with the table's chromatic factor instead.
:: (alter-by) ( p dsemi -- pitch' )
    p step>> p semi>> dsemi +
    p ratio>>
    p step>> p semi>> dsemi + (table-ratio)
    p step>> p semi>> (table-ratio) / *
    pitch boa ;

: sharp ( pitch -- pitch' ) 1 (alter-by) ;
: flat ( pitch -- pitch' ) -1 (alter-by) ;

! The transposition interval for a spelling difference
! (dstep, dsemi), with the ratio re-derived as an importer
! must: the concert spelling of written C4 resolved under
! a C tonic in the triadic table, except that the table's
! harmonic-seventh B-flat (7/4) is replaced by the minor
! seventh 9/5, so B-flat transposition is the minor tone
! down 9/10 the notation presets use (see
! music.notation b-flat-transposition) and a written
! tonic's table ratio maps to the concert tonic's. Throws
! on a spelling the table does not cover.
:: transposition-interval ( dstep dsemi -- interval )
    triadic-tuning clone :> table
    9/5 { 6 10 } table set-at
    28 0 1 pitch boa [
        table [ 28 dstep + dsemi spelled ratio>> ] with-tuning
    ] with-tonic :> ratio
    dstep dsemi ratio interval boa ;

! The syntonic comma: the gap between the fifth-chain and
! triadic placements of a degree (9/8 against 10/9). Named
! here so other vocabularies (and the Space sync dump,
! tools/sync-space-data.py) read one definition.
CONSTANT: syntonic-comma 81/80

! Comma adjustments change only the ratio, not the spelling.
:: comma-up ( p -- pitch' )
    p step>> p semi>> p ratio>> syntonic-comma * pitch boa ;
:: comma-down ( p -- pitch' )
    p step>> p semi>> p ratio>> syntonic-comma / pitch boa ;

! The septimal comma 64/63 (27.26 cents) is the gap between
! the harmonic seventh 7/4 and the Pythagorean minor
! seventh 16/9 -- the seventh a dominant chord carries
! under the home anchor when its root is the dominant
! degree and the fifth chain spells the seventh degree.
! An anchor shift to the dominant absorbs exactly this
! comma when the chord closes as 4:5:6:7 (see
! music.notation.analysis score-retune/anchored).
:: septimal-comma-up ( p -- pitch' )
    p step>> p semi>> p ratio>> 64/63 * pitch boa ;
:: septimal-comma-down ( p -- pitch' )
    p step>> p semi>> p ratio>> 63/64 * pitch boa ;
