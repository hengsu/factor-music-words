! Ratio distribution demo: triad, septimal seventh,
! comma friction, Z-analogue.
USING: arrays assocs io kernel music.notation
       music.notation.analysis music.notation.model
       music.notation.pitches
       music.notation.ratio-distribution
       music.notation.tuning prettyprint sequences sorting ;
IN: ratio-distribution-demo

:: son ( ratios -- sonority ) 0 1 ratios sonority boa ;

"major triad pairs:" print
{ 1 5/4 3/2 } pair-ratios .
"septimal seventh distribution:" print
{ 1 5/4 3/2 7/4 } son ratio-distribution >alist
[ first ] sort-by .
"Z-analogue {1,9/8,5/4} vs {1,10/9,5/4}:" print
{ 1 9/8 5/4 } son { 1 10/9 5/4 } son same-distribution? .

: comma-score ( -- score )
    [ d4 w , ] voice 1array treble-staff
    [ d4 comma-up w , ] voice 1array bass-staff
    2array piano-staff 1array <score> c4 >>tonic ;

"comma friction (beats):" print
comma-score comma-friction .
"summary:" print
comma-score ratio-distribution-summary print
