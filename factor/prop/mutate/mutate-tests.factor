USING: arrays assocs factor.prop.mutate kernel
sequences sets tools.test ;
IN: factor.prop.mutate.tests

! Mutant generation is deterministic and covers
! both files.  The full run (39 subprocesses,
! about 30 seconds) is mutation. by hand, not a
! unit test.
[ 39 ] [ mutants length ] unit-test
[ t ] [ mutants [ "file" of ] map members
        length 2 = ] unit-test
[ t ] [ mutants [ "description" of ] map
        "ceiling -> floor" swap member? ] unit-test
[ t ] [ mutants [ "description" of ] map
        "drop reverse" swap member? ] unit-test

! Summary arithmetic.
[ { 3 2 1 } ]
[ { H{ { "verdict" "killed" } }
    H{ { "verdict" "killed" } }
    H{ { "verdict" "survived" } } }
  mutation-summary
  dup "total" of swap dup "killed" of
  swap "survived" of 3array ] unit-test
