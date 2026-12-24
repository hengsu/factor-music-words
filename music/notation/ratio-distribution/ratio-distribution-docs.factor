USING: help.markup help.syntax kernel
       music.notation.ratio-distribution sequences ;
IN: music.notation.ratio-distribution

HELP: pair-ratios
{ $values { "ratios" "pitch-class ratios" }
    { "pairs" "pair quotients in [1,2), sorted" } }
{ $description "Every unordered pair quotient, octave-reduced." } ;

HELP: ratio-distribution
{ $values { "sonority" "sonority" }
    { "assoc" "ratio to count" } }
{ $description "Count pair ratios by exact ratio; ratios past the default limit 128 (numerator and denominator) fall into \"other\". ratio-distribution/limit sets the bound." } ;

HELP: score-ratio-distribution
{ $values { "score" "score" }
    { "assoc" "ratio to duration-weighted count" } }
{ $description "The distribution over every sonority of the score, weighted by duration: a fingerprint under the current ratios." } ;

HELP: comma-friction
{ $values { "score" "score" }
    { "beats" "weighted 81/80 count" } }
{ $description "Duration-weighted syntonic-comma pairs. A quantity equal temperament cannot express." } ;

HELP: same-distribution?
{ $values { "sonority1" "sonority" }
    { "sonority2" "sonority" } { "?" "boolean" } }
{ $description "The Z-relation analogue: same distribution, whatever the pitch sets. Major and minor triads share one; the vector does not see inversion." } ;

HELP: distribution-distance
{ $values { "assoc1" "distribution" }
    { "assoc2" "distribution" }
    { "distance" "in [0,1]" } }
{ $description "Half the L1 distance between normalized shares, for comparing fingerprints across tuning tables or pieces." } ;

HELP: ratio-distribution-summary
{ $values { "score" "score" }
    { "summary" "Japanese one-liner" } }
{ $description "The five heaviest components, ratio and weighted count." } ;

ARTICLE: "music.notation.ratio-distribution" "Ratio distribution"
"The interval-class vector transplanted to exact ratios (Open Music Theory v2 set theory): pair ratios of a sonority counted by name within a limit, duration-weighted over a score, with comma friction and a distribution distance. See examples/ratio-distribution.md." ;

ABOUT: "music.notation.ratio-distribution"
