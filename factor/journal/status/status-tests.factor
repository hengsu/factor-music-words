USING: accessors assocs eval factor.journal
factor.journal.status factor.journal.verify
factor.journal.verify.demo io.directories io.files
io.files.info io.pathnames kernel namespaces prettyprint
sequences tools.test vocabs ;
IN: factor.journal.status.tests

! The verification-state assertion invokes Lean through the
! queue; it skips (trivially passes) where no Lean executable
! is available, same pattern as factor.journal.verify tests.
: (lean-available?) ( -- ? )
    home ".elan/bin/lean" append-path file-exists? ;

: guarded-unit-test ( expected quot -- )
    (lean-available?) [ unit-test ]
    [ 2drop { } [ ] unit-test ] if ; inline

: when-lean ( quot -- )
    (lean-available?) [ call ] [ drop ] if ; inline

: tmp-journal ( -- path )
    "/tmp/factor-status-test/journal.jsonl" ;

: tmp-status ( -- assoc )
    "factor.journal.status.tmpdemo" "tmp-double"
    word-status/named ;

! Scenario: journal running, a word and its referrer defined
! by eval (listener provenance, no location).
[ ] [
    "/tmp/factor-status-test" make-directories
    tmp-journal dup file-exists? [ delete-file ] [ drop ] if
    tmp-journal start-journal
    "USING: kernel math ; IN: factor.journal.status.tmpdemo\n"
    ": tmp-double ( x -- y ) 2 * ;\n"
    ": tmp-quad ( x -- y ) tmp-double tmp-double ;"
    append append eval( -- )
] unit-test

{ t } [ tmp-status "exists" of ] unit-test
{ "( x -- y )" } [ tmp-status "effect" of ] unit-test
{ t } [ tmp-status "journal" of "running" of ] unit-test
{ t } [
    tmp-status "journal" of "files" of first "changes" of
    empty? not
] unit-test
{ t } [
    tmp-status "referrers" of
    [ "name" of "tmp-quad" = ] any?
] unit-test
{ "unknown" } [
    tmp-status "verification" of "state" of
] unit-test
{ t } [
    tmp-status "laws-cases" of "note" of >boolean
] unit-test

! After stopping, the default view says no journal running;
! the explicit-path view still reads the history.
[ ] [ stop-journal ] unit-test
{ f } [ tmp-status "journal" of "running" of ] unit-test
{ "no journal running" } [
    tmp-status "journal" of "note" of
] unit-test
{ t } [
    "factor.journal.status.tmpdemo" "tmp-double" tmp-journal
    word-status/named-from "journal" of "changes" of
    empty? not
] unit-test

! Missing word: exists=f, sections still filled.
{ f } [
    "factor.journal.verify.demo" "no-such-word"
    word-status/named "exists" of
] unit-test

! Declared demo vocabulary: source slice, laws and cases
! mentioning the word, verification state after queueing.
{ "slice-parser" } [
    \ demo-double word-status "source-route" of
] unit-test
{ t } [
    \ demo-double word-status "laws-cases" of "laws" of
    "law_demo_double" swap member?
] unit-test
{ t } [
    \ demo-double word-status "laws-cases" of "cases" of
    "demo-double-case" swap member?
] unit-test

[ ] [
    [ "factor.journal.verify.demo" queue-verify
      drain-verify-queue ] when-lean
] unit-test
{ "proved" } [
    \ demo-double word-status "verification" of "state" of
] guarded-unit-test

! The printing form runs.
{ } [ \ demo-double word-status. ] unit-test
