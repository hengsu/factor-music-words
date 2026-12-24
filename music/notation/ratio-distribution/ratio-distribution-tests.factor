USING: accessors arrays assocs kernel locals math
       music.notation music.notation.analysis
       music.notation.model music.notation.pitches
       music.notation.ratio-distribution
       music.notation.tuning sequences sorting tools.test ;
IN: music.notation.ratio-distribution.tests

:: son ( ratios -- sonority ) 0 1 ratios sonority boa ;

! Pair ratios of a just major triad.
{ { 6/5 5/4 3/2 } }
[ { 1 5/4 3/2 } pair-ratios ] unit-test

! Distribution counts each pair once.
{ 1 1 1 }
[ { 1 5/4 3/2 } son ratio-distribution
  [ 5/4 swap at ] [ 6/5 swap at ] [ 3/2 swap at ] tri ]
unit-test

! Septimal seventh: 7/4, 7/5 and 7/6 components appear.
{ 1 1 1 }
[ { 1 5/4 3/2 7/4 } son ratio-distribution
  [ 7/4 swap at ] [ 7/5 swap at ] [ 7/6 swap at ] tri ]
unit-test

! Past the limit, ratios fall into "other": a tight
! limit of 4 keeps only 3/2, buckets 5/4 and 6/5.
{ 1 2 }
[ { 1 5/4 3/2 } son 4 ratio-distribution/limit
  [ 3/2 swap at ] [ "other" swap at ] bi ] unit-test

! Z-relation analogue: {1, 9/8, 5/4} and {1, 10/9, 5/4}
! have the same distribution, different pitch sets.
{ t }
[ { 1 9/8 5/4 } son { 1 10/9 5/4 } son
  same-distribution? ] unit-test
! Major and minor triads also share a distribution
! ({5/4, 6/5, 3/2} either way): the vector does not
! see inversion, exactly as the interval-class vector
! does not.
{ t }
[ { 1 5/4 3/2 } son { 1 6/5 3/2 } son
  same-distribution? ] unit-test
{ f }
[ { 1 5/4 3/2 } son { 1 4/3 3/2 } son
  same-distribution? ] unit-test

! Distance: identical is 0, disjoint is 1.
{ 0 }
[ { 1 5/4 3/2 } son ratio-distribution dup
  distribution-distance ] unit-test
{ 1 }
[ { 1 3/2 } son ratio-distribution
  { 1 5/4 } son ratio-distribution
  distribution-distance ] unit-test

! Score level: a comma-up D against a plain D is one
! syntonic comma pair sounding for a whole note (4
! beats of friction); a plain triad has none.
: comma-score ( -- score )
    [ d4 w , ] voice 1array treble-staff
    [ d4 comma-up w , ] voice 1array bass-staff
    2array piano-staff 1array <score> c4 >>tonic ;
: triad-score ( -- score )
    [ c5 w , ] voice 1array treble-staff
    [ [ c4 , e4 , g4 , ] cmn-raw chord w , ] voice
    1array bass-staff
    2array piano-staff 1array <score> c4 >>tonic ;

{ 4 } [ comma-score comma-friction ] unit-test
{ 0 } [ triad-score comma-friction ] unit-test
{ t }
[ triad-score ratio-distribution-summary length 0 > ]
unit-test
