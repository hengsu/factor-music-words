USING: accessors arrays assocs kernel locals math
       music.notation music.notation.analysis
       music.notation.develop music.notation.model
       music.notation.pitches music.notation.similarity
       sequences tools.test ;
IN: music.notation.similarity.tests

:: son ( ratios -- sonority ) 0 1 ratios sonority boa ;
: major ( -- sonority ) { 1 5/4 3/2 } son ;
: minor ( -- sonority ) { 1 6/5 3/2 } son ;
: opts ( -- options ) <similarity-options> ;
: rounded ( x -- x' ) 1000 * round 1000 / ;

! Identical densities are 1 at either tuple size.
{ 1 } [ major major opts music-similarity ] unit-test
{ 1 }
[ major major opts 2 similarity-tuple-size
  music-similarity ] unit-test

! Major and minor triads: r = 1 sees the third
! (386 vs 316 cents) and gives 0.869 at sigma 50;
! r = 2 sees only the interval pairs {316, 386, 702}
! either way and cannot distinguish them at all --
! the ratio-distribution result, in continuous form.
{ 0.869 }
[ major minor opts music-similarity rounded ] unit-test
{ 1 }
[ major minor opts 2 similarity-tuple-size
  music-similarity ] unit-test

! Sigma sweep: small sigma is nearly the discrete
! comparison (only the shared root and fifth match,
! 2/3), large sigma makes everything alike.
{ 0.667 0.869 1.0 }
[ major minor opts { 5 50 400 } similarity-sweep
  [ 5 swap at rounded ]
  [ 50 swap at rounded ]
  [ 400 swap at rounded ] tri ] unit-test

! Octave equivalence: exact when periodic, absent
! when not, softened by equivalence-sigma (600 cents
! keeps exp(-1) of the similarity).
{ 1 } [ { 1 } son { 2 } son opts music-similarity ]
unit-test
{ 0.0 }
[ { 1 } son { 2 } son opts f similarity-periodic
  music-similarity rounded ] unit-test
{ 0.368 }
[ { 1 } son { 2 } son
  opts 600 similarity-equivalence-sigma
  music-similarity rounded ] unit-test

! Entropy: a single pitch class at sigma 50 is
! -log(1 / (2 * 50 * sqrt(pi))) = 5.178 nats; the
! triad spreads wider, major and minor equally.
{ 5.178 }
[ { 1 } son opts music-entropy rounded ] unit-test
{ 6.276 6.276 }
[ major opts music-entropy rounded
  minor opts music-entropy rounded ] unit-test

! Points: sonority r = 1 weights are 1, r = 2 gives
! the three pair intervals; aggregation merges equal
! cents in a voice (two quarter c5s, one e5).
{ 3 } [ major opts density-points length ] unit-test
{ 3 }
[ major opts 2 similarity-tuple-size density-points
  length ] unit-test
{ 2 }
[ [ c5 q , c5 , e5 , ] voice opts density-points
  length ] unit-test

! Develop connection: retrograde and augmentation
! keep the pitch multiset, so similarity is 1 while
! their penalties rank them near the bottom; a degree
! transposition keeps a good penalty and a poor
! similarity. Rows sort by similarity first.
: motive ( -- voice )
    [ c5 q , e5 , g5 , e5 , barline ,
      a5 q , g5 , e5 , d5 , ] voice ;

:: row-of ( rows label -- row )
    rows [ first label = ] find nip ;

{ 1 }
[ motive c5 e5 g5 3array opts develop-similarity-rows
  "retrograde" row-of third rounded ] unit-test
{ t }
[ motive c5 e5 g5 3array opts develop-similarity-rows
  dup first third 1 =
  swap last first "degree -1" = and ] unit-test

! A melodic voice has no simultaneous pairs: r = 2
! density is empty and similarity throws.
[ motive motive opts 2 similarity-tuple-size
  music-similarity ] must-fail

! Tuning tables on one score: F sharp is 45/32 in
! triadic and 7/5 in septimal (7.7 cents apart), so
! the same notation retuned is 0.776 similar at
! sigma 5 and 0.997 at sigma 50.
: fis-score ( -- score )
    [ fis4 w , a4 w , ] voice 1array treble-staff
    1array <score> c4 >>tonic ;

{ 0.776 0.997 }
[ fis-score "triadic" score-retune
  fis-score "septimal" score-retune
  opts 5 similarity-sigma music-similarity rounded
  fis-score "triadic" score-retune
  fis-score "septimal" score-retune
  opts music-similarity rounded ] unit-test

! Option validation.
[ opts 0 similarity-sigma ] must-fail
[ opts 3 similarity-tuple-size ] must-fail
[ opts f similarity-periodic
  600 similarity-equivalence-sigma ] must-fail
[ { } { { 0 1 } } opts points-similarity ] must-fail
