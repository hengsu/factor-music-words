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
USING: accessors arrays assocs combinators kernel locals math
       math.functions music.notation.model namespaces sequences ;
IN: music.notation.tuning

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
! does not cover (alter outside -2..2).
:: (table-ratio) ( step semi -- ratio )
    current-tonic get :> tonic
    step tonic step>> - 7 floored-mod :> dstep
    semi tonic semi>> - :> dsemi
    dstep dsemi 12 floored-mod 2array current-tuning get at
    dup [ "degree not in tuning table" throw ] unless
    dsemi dsemi 12 floored-mod - 12 /i 2 swap ^ * ;

PRIVATE>

! spelled: build a pitch from spelling coordinates, resolving the
! ratio in the current tonic/tuning context.
:: spelled ( step semi -- pitch )
    step semi step semi (table-ratio)
    current-tonic get ratio>> * pitch boa ;

! sharp/flat are not constant-interval transpositions: the factor
! comes from the tuning table (C->C# is 25/24, F->F# is 135/128),
! and any deviation from the table is preserved.
:: (alter-by) ( p dsemi -- pitch' )
    p step>> p semi>> dsemi +
    p ratio>>
    p step>> p semi>> dsemi + (table-ratio)
    p step>> p semi>> (table-ratio) / *
    pitch boa ;

: sharp ( pitch -- pitch' ) 1 (alter-by) ;
: flat ( pitch -- pitch' ) -1 (alter-by) ;

! Comma adjustments change only the ratio, not the spelling.
:: comma-up ( p -- pitch' )
    p step>> p semi>> p ratio>> 81/80 * pitch boa ;
:: comma-down ( p -- pitch' )
    p step>> p semi>> p ratio>> 80/81 * pitch boa ;
