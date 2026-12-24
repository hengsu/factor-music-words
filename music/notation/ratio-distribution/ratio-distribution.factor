! Factor Music Words -- ratio distribution vector.
!
! The interval-class vector of set theory (Open Music
! Theory v2, pitch-class sets), transplanted: instead of
! counting interval classes of pitch classes, count the
! exact ratios between pitch classes of a sonority. The
! components do not close finitely -- any rational can
! appear -- so the counted range is a design parameter:
! ratios whose numerator and denominator both fit the
! limit (default 128, wide enough for the commas 81/80,
! 64/63 and 128/125) are counted by name, the rest fall
! into "other". Meantone's rational approximations land
! in "other", which is itself information.
!
! What equal temperament cannot measure shows up here:
! the 81/80 count is comma friction, a 7/4 component is
! septimal colour, and two sonorities with the same
! distribution but different pitch sets are the analogue
! of a Z-relation. Score-level distributions are
! duration-weighted, so they read as a fingerprint of
! the piece under a tuning table and can be compared
! across tables with distribution-distance.
USING: accessors arrays assocs combinators formatting
       kernel locals math math.order math.parser
       music.notation.analysis music.notation.model
       sequences sets sorting strings ;
IN: music.notation.ratio-distribution

CONSTANT: default-ratio-limit 128

<PRIVATE

! Octave-reduce a pair quotient into [1,2).
:: (reduce-pair) ( ratio -- ratio' )
    {
        { [ ratio 2 >= ] [ ratio 2 / (reduce-pair) ] }
        { [ ratio 1 < ] [ ratio 2 * (reduce-pair) ] }
        [ ratio ]
    } cond ;

:: (counted-key) ( ratio limit -- key )
    ratio numerator limit <=
    ratio denominator limit <= and
    [ ratio ] [ "other" ] if ;

:: (add-weighted) ( assoc key weight -- assoc )
    key assoc [ 0 or weight + ] change-at assoc ;

:: (distribution-of) ( ratios limit weight -- assoc )
    H{ } clone :> counts
    ratios length <iota> [| i |
        ratios length <iota> [| j |
            i j < [
                j ratios nth i ratios nth / (reduce-pair)
                limit (counted-key)
                counts swap weight (add-weighted) drop
            ] when
        ] each
    ] each counts ;

PRIVATE>

! pair-ratios: every unordered pair quotient of the
! pitch-class ratios, octave-reduced into [1,2), sorted.
:: pair-ratios ( ratios -- pairs )
    ratios length <iota> [| i |
        ratios length <iota> [| j |
            i j < [
                j ratios nth i ratios nth / (reduce-pair)
            ] [ f ] if
        ] map
    ] map concat sift sort >array ;

! ratio-distribution: count a sonority's pair ratios by
! exact ratio (assoc ratio -> count, "other" for ratios
! past the limit). The /limit form sets the bound.
:: ratio-distribution/limit ( sonority limit -- assoc )
    sonority ratios>> limit 1 (distribution-of) ;

: ratio-distribution ( sonority -- assoc )
    default-ratio-limit ratio-distribution/limit ;

! score-ratio-distribution: duration-weighted counts
! over every sonority of the score.
:: score-ratio-distribution ( score -- assoc )
    H{ } clone :> counts
    score score-sonorities [| sonority |
        sonority ratios>> default-ratio-limit
        sonority duration>> (distribution-of)
        [| key value | counts key value (add-weighted) drop ]
        assoc-each
    ] each counts ;

! comma-friction: duration-weighted count of syntonic
! comma pairs (81/80) in the score. Zero when every
! simultaneity is comma-clean under the current ratios.
: comma-friction ( score -- beats )
    score-ratio-distribution 81/80 swap at 0 or ;

! same-distribution?: the Z-relation analogue -- two
! sonorities whose pair-ratio distributions agree,
! whatever their pitch sets.
:: same-distribution? ( sonority1 sonority2 -- ? )
    sonority1 ratio-distribution
    sonority2 ratio-distribution = ;

! distribution-distance: half the L1 distance between
! the normalized shares of two distributions, in [0,1].
! 0 is the same fingerprint, 1 is disjoint.
:: distribution-distance ( assoc1 assoc2 -- distance )
    assoc1 values sum :> total1
    assoc2 values sum :> total2
    assoc1 keys assoc2 keys append members
    [| key |
        key assoc1 at 0 or total1 /
        key assoc2 at 0 or total2 / - abs
    ] map sum 2 / ;

! ratio-distribution-summary: the five heaviest
! components as one Japanese line, ratio and weighted
! count. "other" is named as such.
:: ratio-distribution-summary ( score -- summary )
    score score-ratio-distribution >alist
    [ second ] sort-by reverse dup length 5 min head
    [ first2 swap dup string?
      [ drop "その他" ]
      [ dup numerator swap denominator "%d/%d" sprintf ] if
      swap "%.1f" sprintf "×" glue ]
    map "、" join ;
