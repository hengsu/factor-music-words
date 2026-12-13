! Factor Music Words -- tuning tables and tonic context.
!
! A tuning table maps a scale degree { dstep mod 7, dsemi mod 12 }
! (relative to the tonic) to a ratio within the octave. The same
! table serves under any tonic. The two tables here differ only in
! where the syntonic comma 81/80 is placed: triadic puts D at
! 10/9 and A at 5/3, fifth-chain puts D at 9/8 and A at 27/16;
! both keep D-A a perfect fifth.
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

! Comma adjustments change only the ratio, not the spelling.
:: comma-up ( p -- pitch' )
    p step>> p semi>> p ratio>> 81/80 * pitch boa ;
:: comma-down ( p -- pitch' )
    p step>> p semi>> p ratio>> 80/81 * pitch boa ;
