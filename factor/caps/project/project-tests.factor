USING: arrays assocs factor.caps factor.caps.project kernel music
sequences tools.test ;
IN: factor.caps.project.tests

! Every public word of the main vocabularies is
! annotated, and no declaration is under-declared
! or over its vocabulary ceiling.
[ { 13 13 } ]
[ "music" caps-coverage
  dup "annotated" of swap "public" of 2array ]
unit-test

[ { } ] [ "music" caps-violations ] unit-test
[ { } ] [ "music.forms" caps-violations ] unit-test
[ { } ] [ "factor.journal.gate" caps-violations ]
unit-test
[ { } ] [ "factor.lean" caps-violations ] unit-test

! Pure vocabularies carry an empty ceiling: music
! needs nothing from the world, only fails.
[ { { } { "division-by-zero" "index-error" "type-error" } } ]
[ \ freqs inferred-caps
  dup "needs" of swap "fails" of 2array ] unit-test
