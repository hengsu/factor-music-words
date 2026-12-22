! Async verification queue (V1 prototype): the second consumer
! of compiler.units definition-observers, beside the journal.
! A compilation unit touching a project vocabulary that carries
! Lean declarations queues that vocabulary; a worker thread
! drains the queue after a debounce quiet period, verifies via
! factor.lean verify-factor-vocab, caches by content hash, and
! reports only regressions (proved/passed names lost versus the
! previous report for the same vocabulary).  V2 adds dependency
! invalidation: a change to a vocabulary requeues declared
! vocabularies whose bridge closure (the USING:/USE: closure
! verify-factor-vocab itself pulls in) contains it, the cache
! key covers the whole closure, and verify-status surfaces
! per-vocabulary state with stale explicit between a change
! and its re-verification.
! See verify-docs.factor for the contract and its limits.
USING: accessors arrays assocs calendar compiler.units
concurrency.locks continuations definitions factor.journal
factor.lean factor.lean.decl factor.lean.private io
io.encodings.utf8 io.files io.files.info io.pathnames hashtables kernel
math namespaces prettyprint sequences sets sorting splitting strings system
threads vocabs vocabs.loader words ;
IN: factor.journal.verify

SYMBOL: verify-queue
SYMBOL: verify-pending-during
SYMBOL: verify-reports
SYMBOL: verify-cache
SYMBOL: verify-regressions
SYMBOL: verify-errors
SYMBOL: verify-cache-hits
SYMBOL: verify-cache-misses
SYMBOL: verify-last-seconds
SYMBOL: verify-debounce-seconds
SYMBOL: verify-running?
SYMBOL: verify-worker?
SYMBOL: verify-last-change
SYMBOL: verify-observer-instance
SYMBOL: verify-lock
SYMBOL: verify-stale
SYMBOL: verify-known
SYMBOL: verify-dependencies

TUPLE: verify-observer ;

DEFER: drain-verify-queue

<PRIVATE

: (init-state) ( -- )
    verify-queue get [
        V{ } clone verify-queue set-global
        V{ } clone verify-pending-during set-global
        H{ } clone verify-reports set-global
        H{ } clone verify-cache set-global
        V{ } clone verify-regressions set-global
        V{ } clone verify-errors set-global
        0 verify-cache-hits set-global
        0 verify-cache-misses set-global
        0.5 verify-debounce-seconds set-global
        nano-count verify-last-change set-global
        <lock> verify-lock set-global
        H{ } clone verify-stale set-global
        H{ } clone verify-known set-global
        H{ } clone verify-dependencies set-global
    ] unless ;

! The bridge invokes "lean" from PATH; when that is unset and
! an elan install exists, point lean-command at it so the
! queue works from a bare listener.
: (ensure-lean-command) ( -- )
    lean-command get [
        home ".elan/bin/lean" append-path dup file-exists?
        [ lean-command set-global ] [ drop ] if
    ] unless ;

: (project-vocab?) ( name -- ? )
    journal-project-prefixes get { "music" "factor." } or
    [ head? ] with any? ;

: (declared-vocab?) ( name -- ? )
    dup (project-vocab?)
    [ lean-declaration-record >boolean ] [ drop f ] if ;

: (changed-vocab-names) ( set -- names )
    members [ dup word? [ vocabulary>> ]
              [ dup vocab? [ name>> ] [ drop f ] if ] if ]
    map [ ] filter members ;

:: (enqueue) ( name -- )
    t name verify-known get set-at
    t name verify-stale get set-at
    verify-lock get [
        verify-running? get
        [ verify-pending-during get ] [ verify-queue get ] if
        dup name swap member? [ drop ] [ name swap push ] if
        nano-count verify-last-change set-global
    ] with-lock ;

! Cache key: the whole bridge closure of the vocabulary
! (itself plus the project vocabularies verify-factor-vocab
! pulls in through USING:/USE:, via factor.lean.private's
! (vocab-closure) -- the same dependency definition the
! verification itself uses, so invalidation and verification
! cannot disagree about what a dependency is; crossref
! uses/usage would miss law-only and type-only dependencies).
! Each closure member contributes its name, source file
! contents, declared source files, type environment, laws,
! cases and declared prelude contents.  A dependency edit
! therefore changes the dependent's key: a stale cache hit
! cannot mask it.
:: (file-text) ( path -- string )
    path file-exists? [ path utf8 file-contents ] [ "" ] if ;

:: (prelude-text) ( record -- string )
    record [ record "prelude-file" of ] [ f ] if :> file
    file [
        record "prelude-dir" of dup
        [ file append-path ] [ drop file ] if (file-text)
    ] [ "" ] if ;

:: (vocab-material) ( name -- string )
    name lean-declaration-record :> record
    name 1array
    name vocab-source-path dup [ (file-text) ] [ drop "" ] if
    1array append
    record [ record "source-files" of [ (file-text) ] map ]
    [ { } ] if append
    record [ record "types" of unparse ] [ "" ] if 1array append
    record [ record "laws" of unparse ] [ "" ] if 1array append
    record [ record "cases" of unparse ] [ "" ] if 1array append
    record (prelude-text) 1array append
    "\n" join ;

! Always a key, declared or not: a manually queued
! undeclared vocabulary must still cache, or its verification
! echo requeues it forever.
:: (cache-key) ( name -- key )
    name (vocab-closure) [ (vocab-material) ] map
    "\n--\n" join journal-hash-string ;

! Declared vocabularies known to the queue whose closure
! contains any of the changed names: the dependents a change
! invalidates.  A closure that cannot be computed (a file
! mid-edit) invalidates nothing this round; the vocabulary's
! own change unit will queue it directly.
:: (dependents-of) ( changed -- names )
    verify-known get keys [
        :> known
        [ known (vocab-closure) changed intersect
          empty? not ]
        [ drop f ] recover
    ] filter ;

! Names present under key in prev but absent in new.
: (lost) ( prev-report new-report key -- names )
    [ of ] curry bi@ diff ;

:: (regression-line) ( name prev new -- line/f )
    prev new "proved" (lost) :> lost-proved
    prev new "passed" (lost) :> lost-passed
    lost-proved empty? lost-passed empty? and [ f ] [
        "REGRESSION " name append
        ": proved lost " append lost-proved unparse append
        ", passed lost " append lost-passed unparse append
    ] if ;

:: (note-report) ( name report -- )
    name verify-reports get at :> prev
    report name verify-reports get set-at
    report "dependencies" of { } or
        name verify-dependencies get set-at
    name verify-stale get delete-at
    prev [
        name prev report (regression-line) dup [
            dup verify-regressions get push print
        ] [ drop ] if
    ] when ;

! Verification reloads source files, which fires both
! observers.  The journal records those units suppressed;
! this queue collects them as pending-during and requeues
! them afterwards, where the cache makes the echo cheap and
! a genuine edit during verification is not lost.
:: (run-verification) ( name -- report )
    journal-suppressed? get-global :> old-suppressed
    journal-provenance get-global :> old-provenance
    t journal-suppressed? set-global
    "verification" journal-provenance set-global
    t verify-running? set-global
    nano-count :> started
    [ name verify-factor-vocab ]
    [ old-suppressed journal-suppressed? set-global
      old-provenance journal-provenance set-global
      f verify-running? set-global ] finally
    nano-count started - 1000000000 / verify-last-seconds
    set-global ;

:: (process-vocab) ( name -- )
    (ensure-lean-command)
    name (cache-key) :> key
    key verify-cache get at :> cached
    cached [
        verify-cache-hits [ 1 + ] change-global
        name cached (note-report)
    ] [
        verify-cache-misses [ 1 + ] change-global
        [ name (run-verification) :> report
          key [ report key verify-cache get set-at ] when
          name report (note-report) ]
        [ :> error
          error name 2array verify-errors get push
          name verify-stale get delete-at
          name verify-reports get at [
              "REGRESSION " name append
              ": verification threw " append
              error unparse append
              dup verify-regressions get push print
          ] when ] recover
    ] if ;

: (take-queue) ( -- names )
    verify-lock get [
        verify-queue get clone
        V{ } clone verify-queue set-global
    ] with-lock ;

: (requeue-pending) ( -- )
    verify-lock get [
        verify-pending-during get clone
        V{ } clone verify-pending-during set-global
    ] with-lock
    [ (enqueue) ] each ;

: (quiet?) ( -- ? )
    nano-count verify-last-change get -
    verify-debounce-seconds get 1000000000 * > ;

: (worker-loop) ( -- )
    verify-worker? get [
        verify-queue get empty? not (quiet?) and
        [ drain-verify-queue ] when
        50 milliseconds sleep
        (worker-loop)
    ] when ;

:: (on-changed) ( set -- )
    set (changed-vocab-names)
    [ ".private" ?tail drop ] map members :> changed
    changed [ (declared-vocab?) ] filter
    changed (dependents-of) append members
    [ (enqueue) ] each ;

M: verify-observer definitions-changed ( set obj -- )
    drop [ (on-changed) ]
    [ nip verify-errors get push ] recover ;

PRIVATE>

! Queue a vocabulary for verification by hand.
: queue-verify ( name -- )
    (init-state) (enqueue) ;

! Process every queued vocabulary now, in the calling thread,
! including the verification-echo requeues (cache hits), so
! stale is cleared when drain returns.  Bounded: a vocabulary
! whose verification keeps throwing and echoing stays queued
! and stale instead of looping forever.  The worker thread
! calls this after the debounce period; tests and the
! listener can call it directly.
:: (drain-rounds) ( rounds -- )
    rounds 0 > verify-queue get empty? not and [
        (take-queue) [ (process-vocab) ] each
        (requeue-pending)
        rounds 1 - (drain-rounds)
    ] when ;

: drain-verify-queue ( -- )
    (init-state) 8 (drain-rounds) ;

<PRIVATE

:: (vocab-state) ( name -- state )
    name verify-stale get key? [ "stale" ] [
        name verify-reports get at :> report
        report [
            report "unsupported" of { } or empty? not
            [ "unsupported" ] [
                report "unproved" of { } or empty? not
                report "failed" of { } or empty? not or
                [ "unproved" ] [ "proved" ] if
            ] if
        ] [ "unverified" ] if
    ] if ;

:: (status-entry) ( name -- assoc )
    name verify-reports get at :> report
    { "vocab" "state" "stale" "proved" "unproved"
      "unsupported" "passed" "failed" "dependencies" }
    name name (vocab-state)
    name verify-stale get key? >boolean 3array
    report [ report "proved" of { } or ] [ { } ] if
    report [ report "unproved" of { } or ] [ { } ] if
    report [ report "unsupported" of { } or ] [ { } ] if
    3array append
    report [ report "passed" of { } or ] [ { } ] if
    report [ report "failed" of { } or ] [ { } ] if
    name verify-dependencies get at { } or 3array append
    zip >hashtable ;

PRIVATE>

! Per-vocabulary verification state for every vocabulary the
! queue knows: state is stale (changed, re-verification not
! yet complete), unverified, unsupported, unproved or proved,
! with the last report's proved/unproved/unsupported/passed/
! failed names and the dependency closure from that report.
: verify-status ( -- entries )
    (init-state)
    verify-known get keys sort [ (status-entry) ] map ;

: verify-status. ( -- )
    verify-status [
        dup "vocab" of write ": " write
        dup "state" of write
        " proved=" write dup "proved" of unparse write
        " unproved=" write dup "unproved" of unparse write
        " unsupported=" write
        "unsupported" of unparse print
    ] each ;

! Register the observer only; drain by hand.
: start-verify-observer ( -- )
    (init-state) (ensure-lean-command)
    verify-observer-instance get [
        verify-observer new
        dup verify-observer-instance set-global
        add-definition-observer
    ] unless ;

! Register the observer and spawn the debounce worker.
: start-verify-queue ( -- )
    start-verify-observer
    verify-worker? get [
        t verify-worker? set-global
        [ (worker-loop) ] "verify-queue" spawn drop
    ] unless ;

: stop-verify-queue ( -- )
    f verify-worker? set-global
    verify-observer-instance get dup [
        remove-definition-observer
        f verify-observer-instance set-global
    ] [ drop ] if ;
