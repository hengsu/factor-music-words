USING: accessors arrays kernel music.notation.model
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
{ 45/32 81/80 * }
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
