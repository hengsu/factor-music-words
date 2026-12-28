USING: accessors arrays assocs kernel math
       music.notation.model music.notation.tuning sequences
       tools.test ;
IN: music.notation.tuning.tests

: ratios ( -- seq )
    { { 28 0 } { 29 2 } { 33 9 } { 31 6 } }
    [ first2 spelled ratio>> ] map ;

! the four tonic/tuning contexts for c4 d4 a4 fis4
{ { 1 10/9 5/3 45/32 } } [ ratios ] unit-test

{ { 1 9/8 27/16 45/32 } }
[ fifth-chain-tuning [ ratios ] with-tuning ] unit-test

{ { 1 9/8 5/3 45/32 } }
[ 32 7 spelled [ ratios ] with-tonic ] unit-test

{ { 1 9/8 27/16 45/32 } }
[ 32 7 spelled
  [ fifth-chain-tuning [ ratios ] with-tuning ] with-tonic ]
unit-test

! sharp/flat take their factor from the table
{ 45/32 } [ 31 5 spelled sharp ratio>> ] unit-test
{ 64/45 } [ 32 7 spelled flat ratio>> ] unit-test
{ 25/24 } [ 28 0 spelled sharp ratio>> ] unit-test

! deviation from the table survives sharp
{ 729/512 }
[ 31 5 spelled comma-up sharp ratio>> ] unit-test

! comma adjustments move only the ratio
{ 10/9 }
[ fifth-chain-tuning
  [ 29 2 spelled comma-down ratio>> ] with-tuning ] unit-test

{ 29 2 }
[ 29 2 spelled comma-up [ step>> ] [ semi>> ] bi ] unit-test

! enharmonic spellings are a comma apart in the table
{ 2048/2025 }
[ 32 6 spelled ratio>> 31 6 spelled ratio>> / ] unit-test

! quarter-tone spellings: natural times quarter-tone-factor
! to the power 2*alter, under the tuning context
{ 35/34 } [ 28 1/2 spelled ratio>> ] unit-test
{ 34/35 } [ 28 -1/2 spelled ratio>> ] unit-test
{ 175/153 } [ 29 5/2 spelled ratio>> ] unit-test
{ 315/272 }
[ fifth-chain-tuning [ 29 5/2 spelled ratio>> ] with-tuning ]
unit-test

! sharp/flat between quarter-tone spellings is exact
{ 42875/39304 } [ 28 1/2 spelled sharp ratio>> ] unit-test
{ 39304/42875 } [ 28 -1/2 spelled flat ratio>> ] unit-test

! a third-of-a-semitone alter is not a spelling here
[ 28 1/3 spelled ] must-fail

! transposition-interval re-derives the preset ratios from
! spelling (B-flat minor tone, not harmonic seventh)
{ 9/10 2/3 3/5 5/6 9/20 }
[ -1 -2 transposition-interval ratio>>
  -4 -7 transposition-interval ratio>>
  -5 -9 transposition-interval ratio>>
  -2 -3 transposition-interval ratio>>
  -8 -14 transposition-interval ratio>> ] unit-test

! septimal: triadic naturals, 7-limit altered degrees;
! C E G Bb closes as 4:5:6:7, C Eb G as 1 : 7/6 : 3/2
{ { 1 10/9 5/4 7/6 7/5 10/7 7/4 } }
[ septimal-tuning [
    { { 28 0 } { 29 2 } { 30 4 } { 30 3 } { 31 6 } { 32 6 }
      { 34 10 } }
    [ first2 spelled ratio>> ] map
] with-tuning ] unit-test

{ 7/4 }
[ septimal-tuning [
    34 10 spelled ratio>> 28 0 spelled ratio>> /
] with-tuning ] unit-test

! meantone: degrees are powers of the rational fifth;
! G is the fifth itself, E its fourth power over two octaves
{ 643/430 }
[ meantone-tuning [ 32 7 spelled ratio>> ] with-tuning ]
unit-test

{ 170940075601/136752040000 }
[ meantone-tuning [ 30 4 spelled ratio>> ] with-tuning ]
unit-test

! the wolf fifth G# up to Eb, exact as a fifth power ratio:
! 2^4 / meantone-fifth^11, 737.64 cents
{ 737.637 }
[ meantone-tuning [
    30 15 spelled ratio>> 32 8 spelled ratio>> /
    ratio-cents 1000 * round 1000 /
] with-tuning ] unit-test

! equal: each degree is 2^(k/12) to well under a
! thousandth of a cent (largest error 0.000644 cents)
{ t }
[ 12 <iota> [| k |
    k equal-semitone-ratios nth ratio-cents k 100 * -
    abs 0.001 <
] all? ] unit-test

{ { 1 1769/1576 3002/1785 1393/985 } }
[ equal-tuning [ ratios ] with-tuning ] unit-test

! enharmonic spellings are exactly equal, B# included
{ 1 }
[ equal-tuning [
    32 6 spelled ratio>> 31 6 spelled ratio>> /
] with-tuning ] unit-test

{ 2 2 }
[ equal-tuning [
    34 12 spelled ratio>> 35 12 spelled ratio>>
] with-tuning ] unit-test

! the octave is exact
{ 2 }
[ equal-tuning [
    35 12 spelled ratio>> 28 0 spelled ratio>> /
] with-tuning ] unit-test

! registry: every name resolves, unknown names throw
{ t } [ "equal" tuning-names member? ] unit-test
{ t }
[ tuning-names [ tuning-by-name assoc? ] all? ] unit-test

[ "pythagorean" tuning-by-name ] must-fail

! septimal comma adjustments: 16/9 down a septimal comma
! is the harmonic seventh 7/4
{ 7/4 }
[ 34 10 16/9 pitch boa septimal-comma-down ratio>> ]
unit-test
{ 16/9 }
[ 34 10 16/9 pitch boa septimal-comma-down
  septimal-comma-up ratio>> ] unit-test

{ 81/80 } [ syntonic-comma ] unit-test
