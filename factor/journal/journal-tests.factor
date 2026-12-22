USING: accessors assocs compiler.units definitions eval factor.journal
factor.journal.demo io.directories io.encodings.utf8 io.files io.files.info
json kernel math namespaces parser prettyprint sequences tools.test
vocabs words ;
IN: factor.journal.tests

: journal-lines ( path -- entries )
    utf8 file-lines [ json> ] map ;

: last-entry ( path -- entry )
    journal-lines last ;

:: defs-field ( entry field -- values )
    "definitions" entry at [ field swap at ] map ;

: define-demo ( name quot -- )
    [ [ "factor.journal.demo" create-word ] dip define ]
    with-compilation-unit ;

! Hash chain and provenance/suppression marks.
"/tmp/factor-journal-test.jsonl" dup dup file-exists? [ delete-file ] [ drop ] if start-journal
"test" set-journal-provenance
"demo-a" [ 1 ] define-demo
t set-journal-suppressed
"demo-b" [ 2 ] define-demo
f set-journal-suppressed
stop-journal

{ 2 } [ "/tmp/factor-journal-test.jsonl" journal-lines length ] unit-test
{ "test" } [ "/tmp/factor-journal-test.jsonl" journal-lines
             first "provenance" swap at ] unit-test
{ "explicit" } [ "/tmp/factor-journal-test.jsonl" journal-lines
                 first "provenance-quality" swap at ] unit-test
{ t } [ "/tmp/factor-journal-test.jsonl" journal-lines first
        "provenance-quality" defs-field
        [ "explicit" = ] all? ] unit-test
{ t } [ "/tmp/factor-journal-test.jsonl" journal-lines
        second "suppressed" swap at ] unit-test
{ t } [ "/tmp/factor-journal-test.jsonl" journal-lines
        [ first "hash" swap at ] [ second "prev" swap at ] bi = ]
      unit-test
{ 0 } [ journal-errors get length ] unit-test

! Observer failure does not break the compilation unit.
! (Parent directory does not exist, so every append fails;
! starting on an existing unreadable path is refused instead.)
"/tmp/factor-journal-no-such-dir/journal.jsonl" start-journal
"demo-c" [ 3 ] define-demo
stop-journal
{ t } [ journal-errors get length 0 > ] unit-test
{ 3 } [ "demo-c" "factor.journal.demo" lookup-word def>> call ] unit-test

! Chain continuation: restarting on the same file inherits
! sequence and previous hash instead of forking from genesis.
"/tmp/factor-journal-resume.jsonl" dup dup file-exists?
[ delete-file ] [ drop ] if start-journal
"demo-d" [ 4 ] define-demo
stop-journal
"/tmp/factor-journal-resume.jsonl" start-journal
"demo-e" [ 5 ] define-demo
stop-journal

{ 2 } [ "/tmp/factor-journal-resume.jsonl" journal-lines length ]
      unit-test
{ 2 } [ "/tmp/factor-journal-resume.jsonl" journal-lines
        second "seq" swap at ] unit-test
{ t } [ "/tmp/factor-journal-resume.jsonl" journal-lines
        [ first "hash" swap at ] [ second "prev" swap at ] bi = ]
      unit-test

! A corrupt tail is refused, never silently restarted.
"not json\n" "/tmp/factor-journal-corrupt.jsonl" utf8
set-file-contents
[ "/tmp/factor-journal-corrupt.jsonl" start-journal ] must-fail
stop-journal
{ "not json" } [ "/tmp/factor-journal-corrupt.jsonl" utf8
                 file-lines first ] unit-test

! Parseable JSON without seq/hash is refused too.
"{ }\n" "/tmp/factor-journal-corrupt.jsonl" utf8 set-file-contents
[ "/tmp/factor-journal-corrupt.jsonl" start-journal ] must-fail
stop-journal

! Provenance inference (limit 2, design B): no mark, so the
! observer infers per definition from its location.  A file
! load records file/inferred; eval and runtime definition
! clear the location and record listener/inferred.
"/tmp/factor-journal-prov.jsonl" dup dup file-exists?
[ delete-file ] [ drop ] if start-journal
"factor/journal/demo/demo.factor" run-file
{ "file" } [ "/tmp/factor-journal-prov.jsonl" last-entry
             "provenance" swap at ] unit-test
{ "inferred" } [ "/tmp/factor-journal-prov.jsonl" last-entry
                 "provenance-quality" swap at ] unit-test
{ t } [ "/tmp/factor-journal-prov.jsonl" last-entry
        "provenance" defs-field [ "file" = ] all? ] unit-test
{ t } [ "/tmp/factor-journal-prov.jsonl" last-entry
        "provenance-quality" defs-field
        [ "inferred" = ] all? ] unit-test

"IN: factor.journal.demo : demo-listener ( -- x ) 7 ;" eval( -- )
{ "listener" } [ "/tmp/factor-journal-prov.jsonl" last-entry
                 "provenance" swap at ] unit-test
{ "inferred" } [ "/tmp/factor-journal-prov.jsonl" last-entry
                 "provenance-quality" swap at ] unit-test

"demo-runtime" [ 8 ] define-demo
{ "listener" } [ "/tmp/factor-journal-prov.jsonl" last-entry
                 "provenance" swap at ] unit-test

! An explicit mark overrides inference, even for a file load.
! (This is also how verification reloads stay explicit:
! verify sets provenance verification plus suppressed.)
"verification" set-journal-provenance
t set-journal-suppressed
"factor/journal/demo/demo.factor" run-file
{ "verification" } [ "/tmp/factor-journal-prov.jsonl" last-entry
                     "provenance" swap at ] unit-test
{ "explicit" } [ "/tmp/factor-journal-prov.jsonl" last-entry
                 "provenance-quality" swap at ] unit-test
{ t } [ "/tmp/factor-journal-prov.jsonl" last-entry
        "provenance" defs-field [ "verification" = ] all? ]
      unit-test
f set-journal-suppressed

! Clearing the mark resumes inference.
f set-journal-provenance
"demo-cleared" [ 9 ] define-demo
{ "listener" } [ "/tmp/factor-journal-prov.jsonl" last-entry
                 "provenance" swap at ] unit-test
{ "inferred" } [ "/tmp/factor-journal-prov.jsonl" last-entry
                 "provenance-quality" swap at ] unit-test

! Agent entry points record explicit agent, never inferred.
"IN: factor.journal.demo : demo-agent ( -- x ) 10 ;" agent-define
{ "agent" } [ "/tmp/factor-journal-prov.jsonl" last-entry
              "provenance" swap at ] unit-test
{ "explicit" } [ "/tmp/factor-journal-prov.jsonl" last-entry
                 "provenance-quality" swap at ] unit-test

"factor/journal/demo/demo.factor" agent-run-file
{ "agent" } [ "/tmp/factor-journal-prov.jsonl" last-entry
              "provenance" swap at ] unit-test
{ t } [ "/tmp/factor-journal-prov.jsonl" last-entry
        "provenance" defs-field [ "agent" = ] all? ] unit-test

[ "demo-agent2" [ 11 ] define-demo ] with-agent-provenance
{ "agent" } [ "/tmp/factor-journal-prov.jsonl" last-entry
              "provenance" swap at ] unit-test

! The agent mark does not leak past its entry point.
"demo-after-agent" [ 12 ] define-demo
{ "listener" } [ "/tmp/factor-journal-prov.jsonl" last-entry
                 "provenance" swap at ] unit-test

! The with- mark forms cover runtime definition and restore.
"test" [ "demo-with" [ 13 ] define-demo ] with-journal-provenance
{ "test" } [ "/tmp/factor-journal-prov.jsonl" last-entry
             "provenance" swap at ] unit-test
{ "explicit" } [ "/tmp/factor-journal-prov.jsonl" last-entry
                 "provenance-quality" swap at ] unit-test
[ "demo-with-suppressed" [ 14 ] define-demo ]
with-journal-suppressed
{ t } [ "/tmp/factor-journal-prov.jsonl" last-entry
        "suppressed" swap at ] unit-test
{ "listener" } [ "/tmp/factor-journal-prov.jsonl" last-entry
                 "provenance" swap at ] unit-test
stop-journal
{ 0 } [ journal-errors get length ] unit-test
