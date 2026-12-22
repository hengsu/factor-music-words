USING: accessors assocs factor.journal factor.journal.gate
factor.journal.replay io.directories io.encodings.utf8 io.files io.files.info
kernel math namespaces sequences strings tools.test vocabs words ;
IN: factor.journal.gate.tests

! The demo vocabulary carries declarations, so proposals to
! it go through the verified gate.  A journal runs through
! the whole scenario so note entries can be checked.
: fresh-journal ( -- )
    "/tmp/factor-journal-gate-test.jsonl"
    dup file-exists? [ dup delete-file ] when
    start-journal ;
fresh-journal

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
"factor.journal.verify.demo"
"USING: kernel math ;\nIN: factor.journal.verify.demo\n: demo-double ( x -- y ) dup + ;\n"
agent-propose good-report set-global

{ "verified" } [ good-report get "mode" of ] unit-test
{ "accepted" } [ good-report get "verdict" of ] unit-test
{ t } [ good-report get "applied" of ] unit-test
{ { "law_demo_double" } }
[ good-report get "baseline" of "proved" of ] unit-test
{ { "law_demo_double" } }
[ good-report get "proposal" of "proved" of ] unit-test
{ [ dup + ] } [ demo-body ] unit-test
{ t } [ good-report get "journal-seq" of integer? ] unit-test

! Law-breaking proposal: rejected, image unchanged.
SYMBOL: bad-report
"factor.journal.verify.demo"
"USING: kernel math ;\nIN: factor.journal.verify.demo\n: demo-double ( x -- y ) dup + dup + ;\n"
agent-propose bad-report set-global

{ "rejected" } [ bad-report get "verdict" of ] unit-test
{ f } [ bad-report get "applied" of ] unit-test
{ { "law_demo_double" } }
[ bad-report get "lost-proved" of ] unit-test
{ [ dup + ] } [ demo-body ] unit-test

! Parse-error proposal: rejected at compile, image unchanged.
SYMBOL: parse-report
"factor.journal.verify.demo"
"USING: kernel math ;\nIN: factor.journal.verify.demo\n: demo-double ( x -- y ) dup + ; ;\n"
agent-propose parse-report set-global

{ "rejected" } [ parse-report get "verdict" of ] unit-test
{ f } [ parse-report get "applied" of ] unit-test
{ t } [ parse-report get "compile-error" of string? ] unit-test
{ [ dup + ] } [ demo-body ] unit-test

! Undeclared vocabulary: compile-only gate, explicitly
! reported, accepted and applied.
SYMBOL: plain-report
"factor.journal.gate.tmpnew"
"USING: kernel math ;\nIN: factor.journal.gate.tmpnew\n: tmpnew-triple ( x -- y ) 3 * ;\n"
agent-propose plain-report set-global

{ "compile-only" } [ plain-report get "mode" of ] unit-test
{ f } [ plain-report get "declared" of ] unit-test
{ "accepted" } [ plain-report get "verdict" of ] unit-test
{ t } [ plain-report get "applied" of ] unit-test
{ t } [ "tmpnew-triple" "factor.journal.gate.tmpnew"
        lookup-word >boolean ] unit-test

! Every proposal left a note entry, in order, and the
! chain (including note entries) verifies.  Accepted
! proposals also left agent-provenance definition entries;
! rejected ones left no definitions.
{ { "accepted" "rejected" "rejected" "accepted" } }
[ gate-notes [ "verdict" of ] map ] unit-test
{ t } [ "/tmp/factor-journal-gate-test.jsonl"
        verify-journal-chain "ok" of ] unit-test
{ t } [ journal-entries
        [ dup "provenance" of "agent" =
          swap "definitions" of empty? not and ] any? ] unit-test

stop-journal
