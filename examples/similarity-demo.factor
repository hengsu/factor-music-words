! Similarity layer demo: major/minor triads at r = 1
! and r = 2, sigma sweep, soft octave equivalence,
! develop candidates by similarity vs penalty, and
! the night piece under four tuning tables.
!
! Run from the repo root:
!   factor -roots=$PWD examples/similarity-demo.factor
USING: accessors arrays assocs formatting io kernel locals
       math music.notation music.notation.analysis
       music.notation.develop music.notation.model
       music.notation.pitches music.notation.similarity
       parser sequences sorting vocabs words ;
IN: similarity-demo

:: son ( ratios -- sonority ) 0 1 ratios sonority boa ;
: major ( -- sonority ) { 1 5/4 3/2 } son ;
: minor ( -- sonority ) { 1 6/5 3/2 } son ;
: opts ( -- options ) <similarity-options> ;

"major vs minor triad, sigma sweep (r = 1):" print
major minor opts { 5 15 30 50 100 200 400 }
similarity-sweep >alist [ first ] sort-by
[ first2 "  sigma %d: %.4f\n" printf ] each
"major vs minor triad, r = 2, sigma 50:" print
major minor opts 2 similarity-tuple-size
music-similarity .
"entropy (nats, sigma 50): single, major, minor" print
{ 1 } son opts music-entropy .
major opts music-entropy .
minor opts music-entropy .
"octave: periodic, non-periodic, soft (600):" print
{ 1 } son { 2 } son opts music-similarity .
{ 1 } son { 2 } son opts f similarity-periodic
music-similarity .
{ 1 } son { 2 } son opts 600 similarity-equivalence-sigma
music-similarity .

: motive ( -- voice )
    [ c5 q , e5 , g5 , e5 , barline ,
      a5 q , g5 , e5 , d5 , ] voice ;

"develop candidates by similarity (penalty beside):"
print
motive c5 e5 g5 3array opts develop-similarity-rows
[| row |
    row second row third row first
    "  penalty %7.3f  similarity %.4f  %s\n" printf
] each

<< "examples/night-piece.factor" run-file >>
: piece ( -- score )
    "piece" "night-piece" lookup-word execute( -- score ) ;

:: show-pair ( name1 name2 r -- )
    { 5 15 50 } [| sigma |
        piece name1 score-retune
        piece name2 score-retune
        opts r similarity-tuple-size sigma similarity-sigma
        music-similarity :> sim
        name1 name2 r sigma sim
        "  %s vs %s r=%d sigma=%d: %.6f\n" printf
    ] each ;

"night piece under tuning tables:" print
"triadic" "septimal" 1 show-pair
"triadic" "septimal" 2 show-pair
"septimal" "meantone" 1 show-pair
"septimal" "meantone" 2 show-pair
"triadic" "fifth-chain" 1 show-pair
"triadic" "fifth-chain" 2 show-pair
"entropy by table (sigma 50, r = 1 / r = 2):" print
{ "triadic" "septimal" "meantone" "fifth-chain" }
[| name |
    piece name score-retune opts music-entropy :> h1
    piece name score-retune
    opts 2 similarity-tuple-size music-entropy :> h2
    name h1 h2 "  %s: %.4f / %.4f\n" printf
] each
