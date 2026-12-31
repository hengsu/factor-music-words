! Scaling measurements for factor.logic-demo (extra/logic
! has no indexing and no tabling).  Run:
!   factor -roots=$PWD -run=factor.logic-demo.bench
! Query time only; fact loading is outside the benchmark.
USING: arrays assocs factor.logic-demo formatting io kernel locals
math sequences tools.time ;
IN: factor.logic-demo.bench

:: chain-deps ( n -- pairs )
    n <iota>
    [ [ 1 + "v%d" sprintf ] [ "v%d" sprintf ] bi 2array ] map ;

:: gen-notes ( steps -- facts )
    steps <iota> [| step |
        { "soprano" "alto" "tenor" "bass" } [| voice |
            voice step
            voice
            { { "soprano" 72 } { "alto" 67 }
              { "tenor" 60 } { "bass" 48 } } at
            step 7 * 5 mod +
            3array
        ] map
    ] map concat ;

: ms. ( ns -- ) 1000000 /f "%.1f ms\n" printf ;

:: bench-dependencies ( n -- )
    n chain-deps load-dependency-facts
    n "v%d" sprintf :> top
    n "chain %d: dependencies-of top " printf flush
    [ top dependencies-of drop ] benchmark ms. ;

:: bench-dependents ( n -- )
    n chain-deps load-dependency-facts
    n "chain %d: dependents-of v0    " printf flush
    [ "v0" dependents-of drop ] benchmark ms. ;

:: bench-notes ( steps -- )
    steps gen-notes load-note-facts
    steps 4 * steps
    "notes %d facts (%d steps): parallel-fifths " printf flush
    [ parallel-fifths drop ] benchmark ms. ;

: bench ( -- )
    { 100 300 1000 } [ bench-dependencies ] each
    { 30 100 300 } [ bench-dependents ] each
    { 25 50 100 250 } [ bench-notes ] each
    reset-demo-facts ;

MAIN: bench
