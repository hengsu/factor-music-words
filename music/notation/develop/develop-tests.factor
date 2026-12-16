USING: accessors arrays kernel locals math music.notation
       music.notation.develop music.notation.model
       music.notation.pitches music.notation.sounding
       sequences sorting tools.test ;
IN: music.notation.develop.tests

: motive ( -- voice )
    [ c5 q , e5 , g5 , e5 , barline ,
      a5 q , g5 , e5 , d5 , ] voice ;

: labels ( candidates -- seq ) [ label>> ] map ;

:: find-label ( candidates label -- candidate )
    candidates [ label>> label = ] find nip ;

: ratios-of ( candidate -- seq )
    voice>> >sounding [ second ] map ;

! 26 moves, all validation-error-free for this motive
{ 26 }
[ motive motive-candidates length ] unit-test

{ t }
[ motive motive-candidates
  [ metrics>> errors>> zero? ] all? ] unit-test

! ranking is deterministic and sorted by penalty
:: ranking-check ( -- same? sorted? )
    motive motive-candidates :> a
    motive motive-candidates :> b
    a labels b labels =
    a [ candidate-penalty ] map dup sort = ;

{ t t } [ ranking-check ] unit-test

! the original and its ornament rank near the top; strict
! inversion about c5 leaves the key and ranks last
{ "inversion" }
[ motive motive-candidates last label>> ] unit-test

{ t }
[ motive motive-candidates 3 head labels
  "original" swap member? ] unit-test

! known transformations are exact: degree +2 shifts every
! step by two (c5 e5 g5 e5 a5 g5 e5 d5 -> e5 g5 b5 g5
! c6 b5 g5 f5), ratios re-resolved triadic
{ { 5/2 3 15/4 3 4 15/4 3 8/3 } }
[ motive motive-candidates "degree +2" find-label
  ratios-of ] unit-test

! retrograde reverses the sounding ratios
{ { 20/9 5/2 3 10/3 5/2 3 5/2 2 } }
[ motive motive-candidates "retrograde" find-label
  ratios-of ] unit-test

! augmentation doubles beats, diminution halves them
:: beats-check ( -- aug dim )
    motive motive-candidates :> cs
    cs "augmentation" find-label metrics>> beats>>
    cs "diminution" find-label metrics>> beats>> ;

{ 16 4 } [ beats-check ] unit-test

! fragments keep one bar each; head starts on c5 (ratio 2),
! tail on a5 (10/3)
:: fragment-check ( -- head tail )
    motive motive-candidates :> cs
    cs "head fragment" find-label ratios-of first
    cs "tail fragment" find-label ratios-of first ;

{ 2 10/3 } [ fragment-check ] unit-test

! imitation score holds two voices, answer enters a bar
! later at the fifth (first sounding onset 4, ratio 3/2)
:: imitation-check ( -- voices first-event )
    motive motive-candidates "imitation at the fifth"
    find-label :> candidate
    candidate score>> score-voices length
    candidate voice>> >sounding first ;

{ 2 { 4 3 1 } } [ imitation-check ] unit-test

! metrics sanity: original contour is 1, range just under
! 9 semitones (c5..a5 at 5/3), exact-fraction 3/4, ji
! deviation under a cent against its own tonic triad
:: metrics-check ( -- contour range? exact ji? )
    motive motive-candidates "original" find-label
    metrics>> :> m
    m contour>>
    m range-semitones>> dup 8 > swap 9 < and
    m exact-fraction>>
    m ji-mean-cents>> 1 < ;

{ 1 t 3/4 t } [ metrics-check ] unit-test

! explicit harmony: the original fits its C major triad
! better than an F# major triad
{ t }
[ motive c5 e5 g5 3array develop-candidates
  "original" find-label metrics>> ji-mean-cents>>
  motive fis4 ais4 cis5 3array develop-candidates
  "original" find-label metrics>> ji-mean-cents>> < ]
unit-test

! develop-top takes the best n
{ 5 }
[ motive { } 5 develop-top length ] unit-test

! a motive with no pitched note throws
{ t }
[ [ [ r q , ] voice motive-candidates ]
  [ drop t ] recover ] unit-test

! Penalty weights are named constants (Space sync reads them).
{ 2 10 4 -5 }
[ "range-excess" develop-penalty-coefficients at
  "contour" develop-penalty-coefficients at
  "length" develop-penalty-coefficients at
  "exact-fraction" develop-penalty-coefficients at ] unit-test
