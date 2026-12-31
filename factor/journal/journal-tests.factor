USING: accessors arrays assocs compiler.units definitions eval
factor.journal factor.journal.demo factor.journal.replay hashtables
io.directories io.encodings.utf8 io.files io.files.info json kernel
math math.parser namespaces parser prettyprint sequences sets
sorting threads tools.test vocabs words ;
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

! Parser slicing (limit 3): definitions from a file are
! captured by exact range, route/quality slice-parser --
! several on one line, ";" inside a string, comments
! between definitions, and the MACRO:/GENERIC:/TUPLE:
! forms.  A file the scanner cannot bound (STRING:) falls
! back to the heuristic line slice, route file.
:: def-by-name ( entry name -- definition/f )
    entry "definitions" swap at
    [ "name" swap at name = ] find nip ;

"/tmp/factor-journal-slice.jsonl" dup dup file-exists?
[ delete-file ] [ drop ] if start-journal
"USING: kernel math strings ;\nIN: factor.journal.demo\n: slice-a ( -- x ) 1 ; : slice-b ( -- s ) \";\" ;\n! comment ; with : fake ( -- x ) 9 ;\nMACRO: slice-mac ( x -- y ) dup + ;\nGENERIC: slice-gen ( x -- y )\nTUPLE: slice-tup { slot integer } ;\n"
"/tmp/factor-journal-slice-defs.factor" utf8
set-file-contents
"/tmp/factor-journal-slice-defs.factor" run-file
{ ": slice-a ( -- x ) 1 ;" }
[ "/tmp/factor-journal-slice.jsonl" last-entry "slice-a"
  def-by-name "source" swap at ] unit-test
{ ": slice-b ( -- s ) \";\" ;" }
[ "/tmp/factor-journal-slice.jsonl" last-entry "slice-b"
  def-by-name "source" swap at ] unit-test
{ "slice-parser" }
[ "/tmp/factor-journal-slice.jsonl" last-entry "slice-b"
  def-by-name "route" swap at ] unit-test
{ "slice-parser" }
[ "/tmp/factor-journal-slice.jsonl" last-entry "slice-b"
  def-by-name "quality" swap at ] unit-test
{ "MACRO: slice-mac ( x -- y ) dup + ;" }
[ "/tmp/factor-journal-slice.jsonl" last-entry "slice-mac"
  def-by-name "source" swap at ] unit-test
{ "GENERIC: slice-gen ( x -- y )" }
[ "/tmp/factor-journal-slice.jsonl" last-entry "slice-gen"
  def-by-name "source" swap at ] unit-test
{ "TUPLE: slice-tup { slot integer } ;" }
[ "/tmp/factor-journal-slice.jsonl" last-entry "slice-tup"
  def-by-name "source" swap at ] unit-test
{ f }
[ "/tmp/factor-journal-slice.jsonl" last-entry "fake"
  def-by-name ] unit-test

"USING: kernel multiline ;\nIN: factor.journal.demo\nSTRING: slice-str\nhello ; world\n;\n"
"/tmp/factor-journal-slice-string.factor" utf8
set-file-contents
"/tmp/factor-journal-slice-string.factor" run-file
{ "file" }
[ "/tmp/factor-journal-slice.jsonl" last-entry "slice-str"
  def-by-name "route" swap at ] unit-test
{ "slice" }
[ "/tmp/factor-journal-slice.jsonl" last-entry "slice-str"
  def-by-name "quality" swap at ] unit-test
{ "STRING: slice-str\nhello ; world\n;" }
[ "/tmp/factor-journal-slice.jsonl" last-entry "slice-str"
  def-by-name "source" swap at ] unit-test
stop-journal
{ 0 } [ journal-errors get length ] unit-test

! Multiple journals at once (limit 4): two journal objects
! with different files and prefixes record the same units
! independently -- a definition is in full in the journal
! whose prefixes match and only a summary count in the other.
SYMBOL: demo-journal
SYMBOL: music-journal

:: fresh-journal ( path prefixes -- journal )
    path dup file-exists? [ delete-file ] [ drop ] if
    path prefixes <journal> ;

: define-music ( name quot -- )
    [ "music.journal-test" create-vocab drop
      [ "music.journal-test" create-word ] dip define ]
    with-compilation-unit ;

: entry-def-names ( entry -- names )
    "name" defs-field ;

: summary-vocabs ( entry -- vocabs )
    "summary" swap at [ first ] map ;

: journal-line-count ( path -- n )
    dup file-exists? [ journal-lines length ] [ drop 0 ] if ;

"/tmp/factor-journal-multi-demo.jsonl" { "factor.journal.demo" }
fresh-journal dup demo-journal set-global journal-start
"/tmp/factor-journal-multi-music.jsonl" { "music" }
fresh-journal dup music-journal set-global journal-start
{ 2 } [ active-journals length ] unit-test
{ f } [ default-journal ] unit-test

"multi-a" [ 21 ] define-demo
{ t } [ "/tmp/factor-journal-multi-demo.jsonl" last-entry
        entry-def-names "multi-a" swap member? ] unit-test
{ f } [ "/tmp/factor-journal-multi-music.jsonl" last-entry
        entry-def-names "multi-a" swap member? ] unit-test
{ t } [ "/tmp/factor-journal-multi-music.jsonl" last-entry
        summary-vocabs "factor.journal.demo" swap member? ]
      unit-test

"multi-b" [ 22 ] define-music
{ t } [ "/tmp/factor-journal-multi-music.jsonl" last-entry
        entry-def-names "multi-b" swap member? ] unit-test
{ f } [ "/tmp/factor-journal-multi-demo.jsonl" last-entry
        entry-def-names "multi-b" swap member? ] unit-test
{ t } [ "/tmp/factor-journal-multi-demo.jsonl" last-entry
        summary-vocabs "music.journal-test" swap member? ]
      unit-test

! Per-journal provenance mark overrides for that journal
! only; the other journal still infers.
demo-journal get "demo-only" journal-set-provenance
"multi-c" [ 23 ] define-demo
{ "demo-only" } [ "/tmp/factor-journal-multi-demo.jsonl"
                  last-entry "provenance" swap at ] unit-test
{ "explicit" } [ "/tmp/factor-journal-multi-demo.jsonl"
                 last-entry "provenance-quality" swap at ]
               unit-test
{ "listener" } [ "/tmp/factor-journal-multi-music.jsonl"
                 last-entry "provenance" swap at ] unit-test
{ "inferred" } [ "/tmp/factor-journal-multi-music.jsonl"
                 last-entry "provenance-quality" swap at ]
               unit-test
demo-journal get f journal-set-provenance

! The global mark applies to every active journal.
"global-mark" set-journal-provenance
"multi-d" [ 24 ] define-demo
{ "global-mark" } [ "/tmp/factor-journal-multi-demo.jsonl"
                    last-entry "provenance" swap at ] unit-test
{ "global-mark" } [ "/tmp/factor-journal-multi-music.jsonl"
                    last-entry "provenance" swap at ] unit-test
f set-journal-provenance

! Per-journal suppression suppresses that journal only.
demo-journal get t journal-set-suppressed
"multi-e" [ 25 ] define-demo
{ t } [ "/tmp/factor-journal-multi-demo.jsonl" last-entry
        "suppressed" swap at ] unit-test
{ f } [ "/tmp/factor-journal-multi-music.jsonl" last-entry
        "suppressed" swap at ] unit-test
demo-journal get f journal-set-suppressed

! journal-with-provenance marks one journal for one unit.
demo-journal get "with-mark"
[ "multi-f" [ 26 ] define-demo ] journal-with-provenance
{ "with-mark" } [ "/tmp/factor-journal-multi-demo.jsonl"
                  last-entry "provenance" swap at ] unit-test
{ "listener" } [ "/tmp/factor-journal-multi-music.jsonl"
                 last-entry "provenance" swap at ] unit-test

! A note goes to its journal only.
SYMBOL: music-lines-before
"/tmp/factor-journal-multi-music.jsonl" journal-line-count
music-lines-before set-global
{ t } [ demo-journal get { { "kind" "multi" } } >hashtable
        "test" journal-record-note integer? ] unit-test
{ "multi" } [ "/tmp/factor-journal-multi-demo.jsonl" last-entry
              "note" swap at "kind" swap at ] unit-test
{ t } [ music-lines-before get
        "/tmp/factor-journal-multi-music.jsonl"
        journal-line-count = ] unit-test

! Stopping one journal leaves the other recording; starting
! it again resumes its chain.
demo-journal get journal-stop
SYMBOL: demo-lines-before
"/tmp/factor-journal-multi-demo.jsonl" journal-line-count
demo-lines-before set-global
"multi-g" [ 27 ] define-demo
{ t } [ demo-lines-before get
        "/tmp/factor-journal-multi-demo.jsonl"
        journal-line-count = ] unit-test
{ t } [ "/tmp/factor-journal-multi-music.jsonl" last-entry
        summary-vocabs "factor.journal.demo" swap member? ]
      unit-test
demo-journal get journal-start
"multi-h" [ 28 ] define-demo
{ t } [ "/tmp/factor-journal-multi-demo.jsonl" last-entry
        entry-def-names "multi-h" swap member? ] unit-test
{ t } [ "/tmp/factor-journal-multi-demo.jsonl"
        verify-journal-chain "ok" swap at ] unit-test
{ t } [ "/tmp/factor-journal-multi-music.jsonl"
        verify-journal-chain "ok" swap at ] unit-test
{ 0 } [ demo-journal get errors>> length ] unit-test
{ 0 } [ music-journal get errors>> length ] unit-test

! stop-journal stops only the default journal.
"/tmp/factor-journal-multi-default.jsonl" dup dup file-exists?
[ delete-file ] [ drop ] if start-journal
{ 3 } [ active-journals length ] unit-test
stop-journal
{ f } [ default-journal ] unit-test
SYMBOL: default-lines-before
"/tmp/factor-journal-multi-default.jsonl" journal-line-count
default-lines-before set-global
"multi-i" [ 29 ] define-demo
{ t } [ default-lines-before get
        "/tmp/factor-journal-multi-default.jsonl"
        journal-line-count = ] unit-test
{ t } [ "/tmp/factor-journal-multi-demo.jsonl" last-entry
        entry-def-names "multi-i" swap member? ] unit-test
demo-journal get journal-stop
music-journal get journal-stop
{ 0 } [ active-journals length ] unit-test
{ f } [ demo-journal get { { "kind" "late" } } >hashtable
        "test" journal-record-note ] unit-test

! A corrupt tail is refused for an explicit journal too.
[ "/tmp/factor-journal-corrupt.jsonl" { "music" } <journal> ]
must-fail

! Concurrent writes (limit 4): note calls from threads are
! serialized by the journal's write lock -- intact lines, a
! valid hash chain, sequence numbers 1..100 with no gaps or
! duplicates.
SYMBOL: note-journal
SYMBOL: workers-done

:: note-worker ( worker -- )
    25 [| n |
        note-journal get
        "worker" worker 2array "n" n 2array 2array >hashtable
        "concurrent" journal-record-note drop
        1 sleep
    ] each-integer
    worker workers-done get push ;

:: spawn-note-workers ( -- )
    V{ } clone workers-done set-global
    { 0 1 2 3 }
    [ [ note-worker ] curry "note-worker" spawn drop ] each ;

:: wait-note-workers ( -- )
    2000 [ workers-done get length 4 >= [ ] [ 5 sleep ] if ]
    times ;

"/tmp/factor-journal-concurrent.jsonl" { "factor.journal.demo" }
fresh-journal dup note-journal set-global journal-start
spawn-note-workers
wait-note-workers
note-journal get journal-stop
{ 4 } [ workers-done get length ] unit-test
{ 100 } [ "/tmp/factor-journal-concurrent.jsonl" journal-lines
          length ] unit-test
{ t } [ "/tmp/factor-journal-concurrent.jsonl"
        verify-journal-chain "ok" swap at ] unit-test
{ 100 } [ "/tmp/factor-journal-concurrent.jsonl" journal-lines
          [ "seq" swap at ] map members length ] unit-test
{ 1 } [ "/tmp/factor-journal-concurrent.jsonl" journal-lines
        [ "seq" swap at ] map infimum ] unit-test
{ 100 } [ "/tmp/factor-journal-concurrent.jsonl" journal-lines
          [ "seq" swap at ] map supremum ] unit-test
{ 4 } [ "/tmp/factor-journal-concurrent.jsonl" journal-lines
        [ "note" swap at "worker" swap at ] map members length ]
      unit-test
{ 0 } [ note-journal get errors>> length ] unit-test

! Concurrent notes racing observer records of definitions on
! the main thread: same guarantees, and every definition is
! recorded exactly once.
"/tmp/factor-journal-concurrent-defs.jsonl"
{ "factor.journal.demo" }
fresh-journal dup note-journal set-global journal-start
spawn-note-workers
20 [| n |
    "multi-conc-" n number>string append [ n ] define-demo
] each-integer
wait-note-workers
note-journal get journal-stop
{ 120 } [ "/tmp/factor-journal-concurrent-defs.jsonl"
          journal-lines length ] unit-test
{ t } [ "/tmp/factor-journal-concurrent-defs.jsonl"
        verify-journal-chain "ok" swap at ] unit-test
{ 20 } [ "/tmp/factor-journal-concurrent-defs.jsonl"
         journal-lines [ "definitions" swap at ] map concat
         [ "name" swap at "multi-conc-" head? ] count ]
       unit-test
{ 0 } [ note-journal get errors>> length ] unit-test
{ 0 } [ active-journals length ] unit-test

! Hash-version 2 (2027-01-01 self-check samples 07/08): the
! source body, stack effect and suppressed flag are inside
! the hashed canonical form, so rewriting any of them while
! keeping source-hash and the stored hash no longer
! recomputes.  Entries without hash-version still recompute
! under version 1 (no migration for old journals).
:: v2-test-entry ( -- entry )
    { { "vocab" "factor.journal.demo" } { "name" "v2-demo" }
      { "kind" "word" } { "forgotten" f }
      { "effect" "( -- n )" } { "source" ": v2-demo ( -- n ) 1 ;" }
      { "source-hash" "0123456789abcdef" }
      { "route" "file" } { "quality" "slice" }
      { "provenance" "test" } { "provenance-quality" "explicit" } }
    >hashtable 1array :> defs
    { { "seq" 1 } { "time" "2027-01-01T00:00:00+09:00" }
      { "prev" "0000000000000000" } { "hash-version" 2 }
      { "provenance" "test" } { "provenance-quality" "explicit" }
      { "suppressed" f } { "definitions" defs } { "summary" { } } }
    >hashtable dup dup journal-entry-hash "hash" rot set-at ;

:: tampered-def-field ( entry field value -- entry )
    entry clone :> copy
    "definitions" copy at first clone :> def
    value field def set-at
    def 1array "definitions" copy set-at
    copy ;

{ t } [ v2-test-entry dup journal-entry-hash
        swap "hash" swap at = ] unit-test
{ f } [ v2-test-entry dup "source" ": v2-demo ( -- n ) 9999 ;"
        tampered-def-field journal-entry-hash
        swap "hash" swap at = ] unit-test
{ f } [ v2-test-entry dup "effect" "( -- m )"
        tampered-def-field journal-entry-hash
        swap "hash" swap at = ] unit-test
:: tampered-entry-field ( entry field value -- entry )
    entry clone :> copy
    value field copy set-at
    copy ;

{ f } [ v2-test-entry "suppressed" t tampered-entry-field
        dup journal-entry-hash swap "hash" swap at = ] unit-test
{ f } [ v2-test-entry "hash-version" f tampered-entry-field
        dup journal-entry-hash swap "hash" swap at = ] unit-test

! A version 1 entry (no hash-version) still verifies under
! the old canonical form.
:: v1-test-entry ( -- entry )
    v2-test-entry clone dup "hash-version" swap delete-at
    dup dup journal-entry-hash "hash" rot set-at ;

{ t } [ v1-test-entry dup journal-entry-hash
        swap "hash" swap at = ] unit-test
