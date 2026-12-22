USING: accessors assocs calendar factor.journal.verify
factor.journal.verify.demo io.directories io.encodings.utf8
io.files io.files.info io.pathnames kernel locals math namespaces
prettyprint sequences strings threads tools.test vocabs
vocabs.loader ;
IN: factor.journal.verify.tests

! These tests invoke Lean (through the verification queue /
! proposal gate); they skip (trivially pass) where no Lean
! executable is available, same pattern as factor.lean tests.
: (lean-available?) ( -- ? )
    home ".elan/bin/lean" append-path file-exists? ;

: guarded-unit-test ( expected quot -- )
    (lean-available?) [ unit-test ]
    [ 2drop { } [ ] unit-test ] if ; inline

: when-lean ( quot -- )
    (lean-available?) [ call ] [ drop ] if ; inline


! Scenario vocabulary under /tmp, so the test can break and
! repair its law by editing the file, as a user would.
: tmpdemo-dir ( -- path )
    "/tmp/factor-verify-test/factor/journal/verify/tmpdemo" ;

: tmpdemo-file ( -- path )
    tmpdemo-dir "tmpdemo.factor" append-path ;

:: tmpdemo-source ( body -- string )
    "USING: factor.lean.decl kernel math ;\n"
    "IN: factor.journal.verify.tmpdemo\n" append
    "LEAN-TYPES: { { \"x\" \"Rat\" } { \"y\" \"Rat\" } } ;\n" append
    ": tmp-double ( x -- y ) " append body append " ;\n" append
    "LAWS: { H{ { \"name\" \"law_tmp_double\" }\n" append
    " { \"statement\" \"∀ (x : Rat), tmpDouble x = x + x\" } } } ;\n"
    append
    "CASES: { H{ { \"name\" \"tmp-double-case\" }\n" append
    " { \"lean\" \"tmpDouble (3/2)\" }\n" append
    " { \"factor\" [ 3/2 tmp-double ] } } } ;\n" append ;

: write-tmpdemo ( body -- )
    tmpdemo-dir make-directories
    tmpdemo-source tmpdemo-file utf8 set-file-contents ;

: tmpdemo-report ( -- report )
    verify-reports get "factor.journal.verify.tmpdemo" swap at ;

: wait-for-report ( name tries -- ? )
    dup 0 > [
        over verify-reports get at [
            2drop t
        ] [
            200 milliseconds sleep 1 - wait-for-report
        ] if
    ] [ 2drop f ] if ;

! Baseline: observer queues on load, drain verifies, no
! regression is reported for the first report.
[ "dup +" write-tmpdemo
"/tmp/factor-verify-test" add-vocab-root
start-verify-observer
"factor.journal.verify.tmpdemo" require
drain-verify-queue ] when-lean

{ { "law_tmp_double" } }
[ tmpdemo-report "proved" swap at ] guarded-unit-test
{ { "tmp-double-case" } }
[ tmpdemo-report "passed" swap at ] guarded-unit-test
{ 0 } [ verify-regressions get length ] guarded-unit-test

! Unchanged requeue is a cache hit, not a Lean run.
SYMBOL: hits-before
[ verify-cache-hits get hits-before set-global
"factor.journal.verify.tmpdemo" queue-verify
drain-verify-queue ] when-lean
{ t } [ verify-cache-hits get hits-before get > ] guarded-unit-test

! Breaking the definition in the file and reloading queues
! re-verification; the lost law and case are reported.
[ "dup + dup +" write-tmpdemo
"factor.journal.verify.tmpdemo" reload
drain-verify-queue ] when-lean

{ { } } [ tmpdemo-report "proved" swap at ] guarded-unit-test
{ 1 } [ verify-regressions get length ] guarded-unit-test
{ t } [ verify-regressions get first
        "REGRESSION factor.journal.verify.tmpdemo" head? ]
      guarded-unit-test

! A harmless edit (same body, comment only via whitespace in
! the body) re-verifies without a new regression.
[ "dup  +" write-tmpdemo
"factor.journal.verify.tmpdemo" reload
drain-verify-queue ] when-lean
{ 1 } [ verify-regressions get length ] guarded-unit-test

! Async worker: queue the demo vocabulary and wait for the
! debounce worker to produce its report without draining.
[ stop-verify-queue
0.1 verify-debounce-seconds set-global
start-verify-queue
"factor.journal.verify.demo" queue-verify ] when-lean
{ t } [ "factor.journal.verify.demo" 100 wait-for-report ]
      guarded-unit-test
{ { "law_demo_double" } }
[ verify-reports get "factor.journal.verify.demo" swap at
  "proved" swap at ] guarded-unit-test
[ stop-verify-queue ] when-lean

! V2 dependency chain under /tmp: tmpuser's law depends on
! tmpdep's word; tmpdep carries no declarations of its own.
: tmpdep-dir ( -- path )
    "/tmp/factor-verify-test/factor/journal/verify/tmpdep" ;

: tmpuser-dir ( -- path )
    "/tmp/factor-verify-test/factor/journal/verify/tmpuser" ;

:: write-tmpdep ( body -- )
    tmpdep-dir make-directories
    "USING: kernel math ;\n"
    "IN: factor.journal.verify.tmpdep\n" append
    ": tmp-base ( x -- y ) " append body append " ;\n" append
    tmpdep-dir "tmpdep.factor" append-path
    utf8 set-file-contents ;

: write-tmpuser ( -- )
    tmpuser-dir make-directories
    "USING: factor.journal.verify.tmpdep factor.lean.decl kernel math ;\n"
    "IN: factor.journal.verify.tmpuser\n" append
    "LEAN-TYPES: { { \"x\" \"Rat\" } { \"y\" \"Rat\" } } ;\n" append
    ": tmp-quad ( x -- y ) tmp-base tmp-base ;\n" append
    "LAWS: { H{ { \"name\" \"law_tmp_quad\" }\n" append
    " { \"statement\" \"∀ (x : Rat), tmpQuad x = x + x + x + x\" }\n"
    append
    " { \"tactic\" \"intro x\\n  simp [tmpQuad, tmpBase, Rat.add_assoc]\" } } } ;\n"
    append
    "CASES: { H{ { \"name\" \"tmp-quad-case\" }\n" append
    " { \"lean\" \"tmpQuad 2\" }\n" append
    " { \"factor\" [ 2 tmp-quad ] } } } ;\n" append
    tmpuser-dir "tmpuser.factor" append-path
    utf8 set-file-contents ;

: tmpuser-report ( -- report )
    verify-reports get "factor.journal.verify.tmpuser" swap at ;

: tmpuser-status ( -- entry )
    verify-status
    [ "vocab" of "factor.journal.verify.tmpuser" = ] find nip ;

SYMBOL: regressions-before
SYMBOL: hits-before-v2

! Baseline: loading tmpuser queues it; drain proves its law,
! records tmpdep as a dependency, and clears stale.
[ "dup +" write-tmpdep ] when-lean
[ write-tmpuser ] when-lean
[ start-verify-observer ] when-lean
[ "factor.journal.verify.tmpuser" require ] when-lean
[ drain-verify-queue ] when-lean
{ { "law_tmp_quad" } }
[ tmpuser-report "proved" swap at ] guarded-unit-test
{ t } [ tmpuser-report "dependencies" swap at
        "factor.journal.verify.tmpdep" swap member? ] guarded-unit-test
{ "proved" } [ tmpuser-status "state" of ] guarded-unit-test
{ f } [ tmpuser-status "stale" of ] guarded-unit-test
[ verify-regressions get length regressions-before set-global ] when-lean

! Breaking the dependency (tmp-base quadruples instead of
! doubling) and reloading only tmpdep: tmpuser is stale and
! queued before drain, then re-verified with a regression.
[ "dup + dup +" write-tmpdep ] when-lean
[ "factor.journal.verify.tmpdep" reload ] when-lean
{ "stale" } [ tmpuser-status "state" of ] guarded-unit-test
{ t } [ verify-queue get
        "factor.journal.verify.tmpuser" swap member? ] guarded-unit-test
[ drain-verify-queue ] when-lean
{ { } } [ tmpuser-report "proved" swap at ] guarded-unit-test
{ t } [ verify-regressions get length
        regressions-before get > ] guarded-unit-test
{ f } [ tmpuser-status "stale" of ] guarded-unit-test
{ "unproved" } [ tmpuser-status "state" of ] guarded-unit-test
[ verify-regressions get length regressions-before set-global ] when-lean

! A harmless dependency edit (same body, extra whitespace)
! re-verifies tmpuser, restores the proof, no regression.
[ "dup  +" write-tmpdep ] when-lean
[ "factor.journal.verify.tmpdep" reload ] when-lean
{ "stale" } [ tmpuser-status "state" of ] guarded-unit-test
[ drain-verify-queue ] when-lean
{ { "law_tmp_quad" } }
[ tmpuser-report "proved" swap at ] guarded-unit-test
{ t } [ verify-regressions get length
        regressions-before get = ] guarded-unit-test

! Cache does not mask a dependency change: returning tmpdep
! to the exact broken body hits the cached broken report
! (key covers the closure), and the regression still fires
! against the restored proof.
[ verify-cache-hits get hits-before-v2 set-global ] when-lean
[ "dup + dup +" write-tmpdep ] when-lean
[ "factor.journal.verify.tmpdep" reload ] when-lean
[ drain-verify-queue ] when-lean
{ { } } [ tmpuser-report "proved" swap at ] guarded-unit-test
{ t } [ verify-cache-hits get hits-before-v2 get > ] guarded-unit-test
{ t } [ verify-regressions get length
        regressions-before get > ] guarded-unit-test
[ stop-verify-queue ] when-lean
