USING: factor.logic-demo kernel tools.test ;
IN: factor.logic-demo.tests

! Soprano-tenor and bass-soprano move in parallel fifths;
! alto is the only clean voice (and is derived once per note
! fact, so this also checks deduplication).
: flawed-notes ( -- facts )
    {
        { "soprano" 0 67 } { "alto" 0 64 }
        { "tenor" 0 60 } { "bass" 0 48 }
        { "soprano" 1 69 } { "alto" 1 65 }
        { "tenor" 1 62 } { "bass" 1 50 }
    } ;

{ { { "bass" "soprano" 0 } { "soprano" "tenor" 0 } } }
[ flawed-notes load-note-facts parallel-fifths ] unit-test

! Bass-tenor are also in parallel octaves here.
{ { { "bass" "tenor" 0 } } } [ parallel-octaves ] unit-test

{ { "alto" } } [ clean-voices ] unit-test

! Contrary motion between two fifth-class intervals is not
! parallel motion.
{ { } } [
    {
        { "soprano" 0 72 } { "tenor" 0 65 }
        { "soprano" 1 74 } { "tenor" 1 55 }
    } load-note-facts parallel-fifths
] unit-test

! Parallel octaves bass-tenor; no fifths here.
{ { { "bass" "tenor" 0 } } } [
    {
        { "tenor" 0 60 } { "bass" 0 48 }
        { "tenor" 1 62 } { "bass" 1 50 }
    } load-note-facts parallel-octaves
] unit-test

{ { } } [ parallel-fifths ] unit-test

! Loading replaces the fact base.
{ { } } [
    { } load-note-facts parallel-fifths
] unit-test

{ { } } [ clean-voices ] unit-test

! Transitive dependents and dependencies over a small
! vocabulary graph shaped like this repository's.
: demo-deps ( -- pairs )
    {
        { "music.forms" "music" }
        { "music.notation" "music" }
        { "music.notation.harmony" "music.notation" }
        { "factor.journal.verify" "factor.journal" }
        { "factor.journal" "factor.lean" }
    } ;

{ { "music.forms" "music.notation" "music.notation.harmony" } }
[ demo-deps load-dependency-facts "music" dependents-of ]
unit-test

{ { "music" "music.notation" } }
[ "music.notation.harmony" dependencies-of ] unit-test

{ { "factor.journal" "factor.journal.verify" } }
[ "factor.lean" dependents-of ] unit-test

{ { } } [ "no.such.vocab" dependents-of ] unit-test

! Diamond: d is derived twice, reported once.
{ { "b" "c" "d" } } [
    {
        { "b" "a" } { "c" "a" } { "d" "b" } { "d" "c" }
    } load-dependency-facts "a" dependents-of
] unit-test

{ { } } [
    reset-demo-facts "a" dependents-of
] unit-test
