USING: arrays assocs factor.prop kernel locals
sequences tools.test ;
IN: factor.prop.tests

! Deterministic generation: same seed, same phrase.
[ t ] [ 42 prop-seed! gen-phrase
        42 prop-seed! gen-phrase = ] unit-test
[ t ] [ 42 prop-seed! gen-phrase
        43 prop-seed! gen-phrase = not ] unit-test

! Generated notes are { ratio/f dur } pairs.
[ t ] [ 7 prop-seed! gen-note length 2 = ] unit-test

! Every law and extra property holds on 200 trials
! each from seed 42 (25 properties, 5000 inputs).
[ 25 ] [ all-properties length ] unit-test
[ 0 ] [ 200 42 run-properties properties-failures ]
unit-test

! A false property reports a counterexample and
! shrinks it; the shrunk input still fails.
:: false-report ( -- assoc )
    "false" [ { { { 1 1 } { 2 1 } { 3 1 } } } ]
    [ first length 2 < ] 3 42 check-property ;
[ 1 ] [ false-report "failures" of ] unit-test
[ t ] [ false-report "shrunk" of first length 2 = ]
unit-test
[ t ] [ false-report "shrink-steps" of 0 > ] unit-test

! Shrink candidates remove elements and move
! numbers toward 0 and 1.
[ t ] [ { 10 20 } shrink-candidates-of
        { 20 } swap member? ] unit-test
[ t ] [ 10 shrink-candidates-of 1 swap member? ]
unit-test
