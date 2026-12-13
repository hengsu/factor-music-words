USING: accessors arrays kernel math music.notation.model
       music.notation.tuning sequences tools.test ;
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
