USING: accessors assocs factor.journal factor.journal.gate
factor.journal.replay io.directories io.encodings.utf8 io.files io.files.info io.pathnames
kernel math namespaces sequences strings tools.test vocabs words ;
IN: factor.journal.gate.tests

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


! The demo vocabulary carries declarations, so proposals to
! it go through the verified gate.  A journal runs through
! the whole scenario so note entries can be checked.
: fresh-journal ( -- )
    "/tmp/factor-journal-gate-test.jsonl"
    dup file-exists? [ dup delete-file ] when
    start-journal ;
[ fresh-journal ] when-lean

: demo-body ( -- body )
    "demo-double" "factor.journal.verify.demo" lookup-word
    def>> ;

: journal-entries ( -- entries )
    "/tmp/factor-journal-gate-test.jsonl" read-journal ;

: gate-notes ( -- notes )
    journal-entries [ "note" of ] filter
    [ "note" of ] map ;

! Good proposal: same body, accepted, applied, recorded.
SYMBOL: good-report
[ "factor.journal.verify.demo"
"USING: kernel math ;\nIN: factor.journal.verify.demo\n: demo-double ( x -- y ) dup + ;\n"
agent-propose good-report set-global ] when-lean

{ "verified" } [ good-report get "mode" of ] guarded-unit-test
{ "accepted" } [ good-report get "verdict" of ] guarded-unit-test
{ t } [ good-report get "applied" of ] guarded-unit-test
{ { "law_demo_double" } }
[ good-report get "baseline" of "proved" of ] guarded-unit-test
{ { "law_demo_double" } }
[ good-report get "proposal" of "proved" of ] guarded-unit-test
{ [ dup + ] } [ demo-body ] guarded-unit-test
{ t } [ good-report get "journal-seq" of integer? ] guarded-unit-test

! Law-breaking proposal: rejected, image unchanged.
SYMBOL: bad-report
[ "factor.journal.verify.demo"
"USING: kernel math ;\nIN: factor.journal.verify.demo\n: demo-double ( x -- y ) dup + dup + ;\n"
agent-propose bad-report set-global ] when-lean

{ "rejected" } [ bad-report get "verdict" of ] guarded-unit-test
{ f } [ bad-report get "applied" of ] guarded-unit-test
{ { "law_demo_double" } }
[ bad-report get "lost-proved" of ] guarded-unit-test
{ [ dup + ] } [ demo-body ] guarded-unit-test

! The rejection carries a single-step trace of the case,
! replayed under the proposal body (dup + dup +, leaving
! 6; the case itself still passes differential testing
! because Factor and Lean changed together, so the trace
! is triggered by the lost law).
{ t }
[ bad-report get "traces" of "demo-double-case" of
  dup [ "dup" swap subseq? ] any?
  swap last "=> { 6 }" = and ] guarded-unit-test
{ t }
[ bad-report get gate-report-traces. t ] guarded-unit-test
{ t }
[ good-report get "traces" of >alist empty? ]
guarded-unit-test

! Parse-error proposal: rejected at compile, image unchanged.
SYMBOL: parse-report
[ "factor.journal.verify.demo"
"USING: kernel math ;\nIN: factor.journal.verify.demo\n: demo-double ( x -- y ) dup + ; ;\n"
agent-propose parse-report set-global ] when-lean

{ "rejected" } [ parse-report get "verdict" of ] guarded-unit-test
{ f } [ parse-report get "applied" of ] guarded-unit-test
{ t } [ parse-report get "compile-error" of string? ] guarded-unit-test
{ [ dup + ] } [ demo-body ] guarded-unit-test

! Undeclared vocabulary: compile-only gate, explicitly
! reported, accepted and applied.
SYMBOL: plain-report
[ "factor.journal.gate.tmpnew"
"USING: kernel math ;\nIN: factor.journal.gate.tmpnew\n: tmpnew-triple ( x -- y ) 3 * ;\n"
agent-propose plain-report set-global ] when-lean

{ "compile-only" } [ plain-report get "mode" of ] guarded-unit-test
{ f } [ plain-report get "declared" of ] guarded-unit-test
{ "accepted" } [ plain-report get "verdict" of ] guarded-unit-test
{ t } [ plain-report get "applied" of ] guarded-unit-test
{ t } [ "tmpnew-triple" "factor.journal.gate.tmpnew"
        lookup-word >boolean ] guarded-unit-test

! Every proposal left a note entry, in order, and the
! chain (including note entries) verifies.  Accepted
! proposals also left agent-provenance definition entries;
! rejected ones left no definitions.
{ { "accepted" "rejected" "rejected" "accepted" } }
[ gate-notes [ "verdict" of ] map ] guarded-unit-test
{ t } [ "/tmp/factor-journal-gate-test.jsonl"
        verify-journal-chain "ok" of ] guarded-unit-test
{ t } [ journal-entries
        [ dup "provenance" of "agent" =
          swap "definitions" of empty? not and ] any? ] guarded-unit-test

! Parser-based proposal scan (limit 3): several definitions
! on one line, a semicolon inside a string and a trailing
! comment propose and apply cleanly.  (Shadow-file removal
! of these shapes is covered in factor.journal.slice
! tests; a declared-vocabulary proposal in this shape can
! still fail in the Lean translator's line-based splitter.)
SYMBOL: shape-report
[ "factor.journal.gate.tmpshape"
"USING: kernel math strings ;\nIN: factor.journal.gate.tmpshape\n: tmpshape-a ( -- s ) \";\" ; : tmpshape-b ( -- x ) 2 ; ! comment ;\n"
agent-propose shape-report set-global ] when-lean

{ "accepted" } [ shape-report get "verdict" of ]
guarded-unit-test
{ t } [ shape-report get "applied" of ] guarded-unit-test
{ ";" } [ "tmpshape-a" "factor.journal.gate.tmpshape"
          lookup-word def>> call ] guarded-unit-test
{ 2 } [ "tmpshape-b" "factor.journal.gate.tmpshape"
        lookup-word def>> call ] guarded-unit-test

[ stop-journal ] when-lean
