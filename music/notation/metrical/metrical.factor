! Factor Music Words -- metrical dissonance.
!
! Krebs's two kinds (Open Music Theory v2, metrical
! dissonance): grouping dissonance, where layers pulse
! with periods in a non-integer ratio (3 against 2,
! 3 against 4, a 3-beat ostinato in 4/4), and
! displacement dissonance, where a layer of the same
! period is shifted in phase against another layer or
! the beat grid. A layer is inferred, not declared: the
! longest arithmetic run of at least four onsets in a
! voice. Integer period ratios are consonant subdivision
! and are not reported. The realignment period is the
! least common multiple of the two rational periods, so
! a 3-against-2 pair realigns every 3 beats exactly.
! Inference is deliberately narrow: varied rhythms form
! no layer and report nothing, rather than guessing a
! perceived grouping.
USING: accessors arrays combinators kernel locals math
       math.functions math.order music.notation.model
       music.notation.sounding sequences sets sorting ;
IN: music.notation.metrical

TUPLE: metrical-layer voice period phase start end ;
TUPLE: metrical-dissonance
    kind voices periods phases realign ;

:: gcd-of ( a b -- g ) b 0 = [ a ] [ b a b mod gcd-of ] if ;
:: lcm-of ( a b -- n ) a b * a b gcd-of / ;

! Least common multiple of two rational periods, in
! beats: 3/2 and 1 realign at 3, 3 and 4 at 12.
:: realign-period ( period1 period2 -- beats )
    period1 numerator period2 numerator lcm-of
    period1 denominator period2 denominator gcd-of / ;

<PRIVATE

: (onsets) ( voice -- onsets )
    >sounding [ first ] map members sort ;

! Runs of equal gap: { start-index length gap }.
:: (runs) ( onsets -- runs )
    onsets length 2 < [ { } ] [
        onsets length 1 - <iota> [| i |
            i 1 + onsets nth i onsets nth - ] map :> gaps
        gaps { } [| acc gap |
            acc empty? [ { { 0 1 gap } } ] [
                acc last :> run
                run third gap = [
                    acc but-last
                    run first2 1 + gap 3array suffix
                ] [
                    acc run first run second + 1 gap 3array
                    suffix
                ] if
            ] if
        ] reduce
    ] if ;

! Longest run with at least three equal gaps (four
! onsets); ties keep the earliest.
:: (best-run) ( onsets -- run/f )
    onsets (runs) [ second 3 >= ] filter dup empty?
    [ drop f ] [ [ second ] maximum-by ] if ;

:: (layer) ( voice voice-index -- layer/f )
    voice (onsets) :> onsets
    onsets (best-run) dup [
        :> run
        run first onsets nth :> start
        voice-index run third
        start run third mod start
        start run second run third * +
        metrical-layer boa
    ] [ drop f ] if ;

:: (overlap) ( layer1 layer2 -- beats )
    layer1 end>> layer2 end>> min
    layer1 start>> layer2 start>> max - ;

:: (finding) ( kind layer1 layer2 -- finding )
    kind
    layer1 voice>> layer2 voice>> 2array
    layer1 period>> layer2 period>> 2array
    layer1 phase>> layer2 phase>> 2array
    layer1 period>> layer2 period>> realign-period
    metrical-dissonance boa ;

! Grouping: non-integer period ratio, overlapping at
! least one realignment. Displacement: equal periods,
! phases differ modulo the period.
:: (pair-finding) ( layer1 layer2 -- finding/f )
    layer1 period>> layer2 period>> / :> ratio
    layer1 layer2 (overlap) :> overlap
    {
        { [ ratio 1 = ] [
            layer1 phase>> layer2 phase>>
            layer1 period>> mod =
            [ f ] [ "displacement" layer1 layer2 (finding) ]
            if ] }
        { [ ratio numerator 1 = ratio denominator 1 = or ] [ f ] }
        { [ overlap layer1 period>> layer2 period>>
            realign-period < ] [ f ] }
        [ "grouping" layer1 layer2 (finding) ]
    } cond ;

:: (pairs) ( layers -- findings )
    layers length <iota> [| i |
        layers length <iota> [| j |
            i j < [
                i layers nth j layers nth (pair-finding)
            ] [ f ] if
        ] map
    ] map concat sift ;

! The notated meter as a layer: period one bar, phase 0,
! voice -1. A voice layer against it reports grouping
! (ostinato length against the bar) or displacement
! (bar-length period shifted off the barline).
:: (meter-layer) ( score layers -- layer/f )
    score time>> dup [
        time-signature-duration 4 * :> bar-beats
        layers [ end>> ] map dup empty? [ drop 0 ]
        [ maximum ] if :> end
        -1 bar-beats 0 0 end metrical-layer boa
    ] [ drop f ] if ;

PRIVATE>

! Phase of a period-grid against the beat grid, in
! [0,1): 0 is on the beat, 1/2 is the offbeat eighth
! displacement index of a dotted rhythm.
: displacement-index ( phase -- index ) 1 mod ;

: metrical-layers ( score -- layers )
    score-voices [ (layer) ] map-index sift ;

:: metrical-dissonances ( score -- findings )
    score metrical-layers :> layers
    layers (pairs)
    score layers (meter-layer) dup [
        :> meter
        layers [ period>> 2 >= ] filter [ meter (pair-finding) ] map sift append
    ] [ drop ] if ;

: metrical-kinds ( -- kinds )
    { "grouping" "displacement" } ;

: metrical-kind-ja ( kind -- name )
    {
        { "grouping" [ "グルーピング型" ] }
        { "displacement" [ "転位型" ] }
    } case ;

:: metrical-summary ( score -- summary )
    score metrical-dissonances :> findings
    findings empty? [ "拍節的不協和なし" ] [
        findings [ kind>> metrical-kind-ja ] map
        "・" join
    ] if ;
