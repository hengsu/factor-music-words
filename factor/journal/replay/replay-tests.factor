USING: accessors arrays assocs compiler.units definitions eval
factor.journal factor.journal.replay hashtables io.directories
io.encodings.utf8 io.files io.files.info json kernel make math
namespaces parser sequences splitting tools.test vocabs words ;
IN: factor.journal.replay.tests

SYMBOL: chain-report
SYMBOL: tampered-report
SYMBOL: reconstruct-2
SYMBOL: reconstruct-5
SYMBOL: probe-report
SYMBOL: rollback-report
SYMBOL: crafted-report

:: report-field ( report key -- value ) key report at ;

:: definition-status ( report name -- status )
    report "definitions" report-field
    [ "name" report-field name = ] filter first
    "status" report-field ;

: fresh-file ( path -- path )
    dup dup file-exists? [ delete-file ] [ drop ] if ;

! Scenario: file load (slice), define/redefine at the
! listener (lossy), runtime define without effect (lossy),
! forget.  Five entries.
"/tmp/factor-journal-replay.jsonl" fresh-file start-journal
"factor/journal/demo/demo.factor" run-file
"IN: factor.journal.demo : demo-listener ( -- x ) 7 ;" eval( -- )
"IN: factor.journal.demo : demo-listener ( -- x ) 8 ;" eval( -- )
[ "demo-runtime" "factor.journal.demo" create-word
  [ 2 * ] define ] with-compilation-unit
[ "demo-triple" "factor.journal.demo" lookup-word forget ]
with-compilation-unit
stop-journal

"/tmp/factor-journal-replay.jsonl" verify-journal-chain
chain-report set-global
{ t } [ chain-report get "ok" report-field ] unit-test
{ 5 } [ chain-report get "entries" report-field ] unit-test
{ f } [ chain-report get "broken-seq" report-field ] unit-test

! Tampering with a recorded definition breaks the chain at
! that entry: the stored hash no longer recomputes.
"/tmp/factor-journal-replay.jsonl" utf8 file-contents
"demo-listener" "demo-tampered" replace
"/tmp/factor-journal-tampered.jsonl" utf8 set-file-contents
"/tmp/factor-journal-tampered.jsonl" verify-journal-chain
tampered-report set-global
{ f } [ tampered-report get "ok" report-field ] unit-test
{ 2 } [ tampered-report get "broken-seq" report-field ]
      unit-test
{ "hash mismatch" }
[ tampered-report get "reason" report-field ] unit-test
[ "/tmp/factor-journal-tampered.jsonl" 2 rollback-journal-to ]
must-fail

! Reconstruction at seq 2: slice definitions match by
! existence and effect, the lossy one by body hash.
"/tmp/factor-journal-replay.jsonl" 2 reconstruct-journal
reconstruct-2 set-global
{ t } [ reconstruct-2 get "ok" report-field ] unit-test
{ "match" }
[ reconstruct-2 get "demo-double" definition-status ] unit-test
{ "match" }
[ reconstruct-2 get "demo-listener" definition-status ]
unit-test
{ 1 } [ reconstruct-2 get "definitions" report-field
        [ "source-checked" report-field ] count ] unit-test

! Reconstruction at seq 5: the forgotten word is absent,
! the redefined and runtime words match by body hash.
"/tmp/factor-journal-replay.jsonl" 5 reconstruct-journal
reconstruct-5 set-global
{ t } [ reconstruct-5 get "ok" report-field ] unit-test
{ "match" }
[ reconstruct-5 get "demo-runtime" definition-status ]
unit-test
{ t } [ reconstruct-5 get "absent" report-field
        [ "exists" report-field not ] all? ] unit-test
{ 1 } [ reconstruct-5 get "absent" report-field length ]
      unit-test

! Branching probe at seq 2 sees the old state in the
! subprocess and leaves the current image untouched.
"/tmp/factor-journal-replay.jsonl" 2
"IN: factor.journal.demo 21 demo-double . demo-listener ."
journal-branch-probe probe-report set-global
{ t } [ probe-report get "ok" report-field ] unit-test
{ "42\n7" }
[ probe-report get "probe-output" report-field ] unit-test
{ 8 } [ "demo-listener" "factor.journal.demo" lookup-word
        def>> call ] unit-test

! Rollback to seq 2 in the current image: listener back to
! 7, triple restored, runtime forgotten, and the rollback
! itself recorded with provenance rollback, chain intact.
"/tmp/factor-journal-replay.jsonl" 2 rollback-journal-to
rollback-report set-global
{ t } [ rollback-report get "ok" report-field ] unit-test
{ 3 } [ rollback-report get "restored" report-field ]
      unit-test
{ 1 } [ rollback-report get "forgotten" report-field ]
      unit-test
{ t } [ rollback-report get "journal-provenances"
        report-field [ "rollback" = ] all? ] unit-test
{ t } [ rollback-report get "chain-ok" report-field ]
      unit-test
{ 7 } [ "demo-listener" "factor.journal.demo" lookup-word
        def>> call ] unit-test
{ 15 } [ 5 "demo-triple" "factor.journal.demo" lookup-word
         def>> call ] unit-test
{ f } [ "demo-runtime" "factor.journal.demo" lookup-word ]
      unit-test

! A lossy body that does not parse back is reported
! unreplayable, not silently dropped.  Hand-crafted journal
! with a valid chain hash over an unparseable body.
:: write-crafted-journal ( -- )
    [ "vocab" "factor.journal.demo" 2array ,
  "name" "demo-broken" 2array ,
  "kind" "word" 2array ,
  "forgotten" f 2array ,
  "effect" "( -- x )" 2array ,
  "source" "[ nosuch-word-xyz ]" 2array ,
  "source-hash" "[ nosuch-word-xyz ]" journal-hash-string
    2array ,
  "route" "prettyprint" 2array ,
  "quality" "lossy" 2array ,
  "provenance" "test" 2array ,
  "provenance-quality" "explicit" 2array , ]
{ } make >hashtable 1array :> crafted-defs
[ "seq" 1 2array ,
  "time" "2026-12-22T00:00:00Z" 2array ,
  "prev" "0000000000000000" 2array ,
  "provenance" "test" 2array ,
  "provenance-quality" "explicit" 2array ,
  "suppressed" f 2array ,
  "definitions" crafted-defs 2array ,
  "summary" { } 2array , ]
{ } make >hashtable :> crafted-entry
    crafted-entry journal-entry-hash "hash" crafted-entry
    set-at
    crafted-entry >json "\n" append
    "/tmp/factor-journal-crafted.jsonl" utf8
    set-file-contents ;

write-crafted-journal
{ t } [ "/tmp/factor-journal-crafted.jsonl"
        verify-journal-chain "ok" report-field ] unit-test
"/tmp/factor-journal-crafted.jsonl" 1 reconstruct-journal
crafted-report set-global
{ f } [ crafted-report get "ok" report-field ] unit-test
{ "unreplayable" }
[ crafted-report get "demo-broken" definition-status ]
unit-test
{ 1 } [ crafted-report get "replay-errors" report-field
        length ] unit-test

! Head truncation: dropping the first entry is detected by
! the genesis check, and only by it -- the fragment form
! still accepts the remainder as a chain.
"/tmp/factor-journal-replay.jsonl" utf8 file-lines rest
"\n" join "\n" append
"/tmp/factor-journal-headless.jsonl" utf8 set-file-contents
{ f } [ "/tmp/factor-journal-headless.jsonl"
        verify-journal-chain "ok" report-field ] unit-test
{ f } [ "/tmp/factor-journal-headless.jsonl"
        verify-journal-chain "genesis-ok" report-field ]
      unit-test
{ t } [ "/tmp/factor-journal-headless.jsonl"
        verify-journal-chain/fragment "ok" report-field ]
      unit-test
{ t } [ chain-report get "genesis-ok" report-field ]
      unit-test
{ 5 } [ chain-report get "tail-seq" report-field ] unit-test

! Anchors: the tail pair recorded outside the journal
! vouches for the prefix up to its seq.  A shorter journal
! than the anchor, or a different tail hash at the anchor
! seq, does not match; entries past the anchor are the
! unanchored interval.  (The replay journal has grown past
! seq 5 by the rollback entries, so anchor against its
! first five lines as they stood when chain-report was
! taken.)
"/tmp/factor-journal-replay.jsonl" utf8 file-lines 5 head
"\n" join "\n" append
"/tmp/factor-journal-anchored.jsonl" utf8 set-file-contents
{ 5 } [ "/tmp/factor-journal-anchored.jsonl" journal-anchor
        "tail-seq" report-field ] unit-test
{ t } [ "/tmp/factor-journal-anchored.jsonl"
        chain-report get "tail-seq" report-field
        chain-report get "tail-hash" report-field
        verify-journal-anchored "ok" report-field ] unit-test
{ 5 } [ "/tmp/factor-journal-anchored.jsonl"
        chain-report get "tail-seq" report-field
        chain-report get "tail-hash" report-field
        verify-journal-anchored "anchored-through"
        report-field ] unit-test
{ 0 } [ "/tmp/factor-journal-anchored.jsonl"
        chain-report get "tail-seq" report-field
        chain-report get "tail-hash" report-field
        verify-journal-anchored "unanchored-entries"
        report-field ] unit-test
{ 2 } [ "/tmp/factor-journal-anchored.jsonl" 3
        "/tmp/factor-journal-anchored.jsonl" read-journal
        third "hash" report-field
        verify-journal-anchored "unanchored-entries"
        report-field ] unit-test
"/tmp/factor-journal-anchored.jsonl" utf8 file-lines 4 head
"\n" join "\n" append
"/tmp/factor-journal-short.jsonl" utf8 set-file-contents
{ f } [ "/tmp/factor-journal-short.jsonl"
        chain-report get "tail-seq" report-field
        chain-report get "tail-hash" report-field
        verify-journal-anchored "anchor-ok" report-field ]
      unit-test
{ f } [ "/tmp/factor-journal-anchored.jsonl" 5
        "0000000000000000" verify-journal-anchored
        "ok" report-field ] unit-test
{ f } [ "/tmp/factor-journal-anchored.jsonl" 5
        "0000000000000000" verify-journal-anchored
        "anchored-through" report-field ] unit-test
{ t } [ "/tmp/factor-journal-anchored.jsonl"
        chain-report get "tail-seq" report-field
        chain-report get "tail-hash" report-field
        verify-journal-anchored/exact "ok" report-field ]
      unit-test
{ f } [ "/tmp/factor-journal-replay.jsonl"
        chain-report get "tail-seq" report-field
        chain-report get "tail-hash" report-field
        verify-journal-anchored/exact "ok" report-field ]
      unit-test
