! Journal replay (J2): chain verification, reconstruction
! checking in a fresh subprocess, branching probes, and
! definition-level rollback in the current image.
!
! The journal is history, not the canonical source: replay
! re-evaluates recorded sources, whose fidelity is the
! recorded quality.  exact/slice/slice-parser sources are definition text
! replayed under IN: <vocab> (the original USING: is not
! recorded, so a source needing other vocabularies can fail
! to parse and is reported, not hidden).  lossy sources are
! prettyprinted bodies: with a recorded effect they are
! redefined textually, without one the body quotation is
! parsed and defined directly.  A lossy body that does not
! parse back (locals, unqualified names) is unreplayable and
! reported as such.
USING: accessors arrays assocs calendar combinators
compiler.units continuations definitions effects eval
factor.journal hashtables io io.directories io.encodings.utf8 io.files
io.files.info io.launcher io.pathnames json kernel make math
math.parser namespaces parser prettyprint sequences sets
sorting splitting strings system vocabs words ;
IN: factor.journal.replay

DEFER: read-journal

<PRIVATE

CONSTANT: replay-marker "JOURNAL-REPLAY-JSON:"

: field ( assoc key -- value ) swap at ;

:: set-field ( value assoc key -- assoc )
    value key assoc set-at assoc ;

: def-key ( def -- key )
    [ "vocab" field ] [ "name" field ] bi ":" glue ;

: entry-defs ( entry -- defs ) "definitions" field ;

: entries-up-to ( entries seq -- entries )
    '[ "seq" field _ <= ] filter ;

: entries-after ( entries seq -- entries )
    '[ "seq" field _ > ] filter ;

! Fold entries into the definition state they leave behind:
! key "vocab:name" -> the defining entry's definition assoc,
! with "_seq" added.  Vocabulary objects are not state.
:: fold-state ( entries -- state )
    H{ } clone :> state
    entries [| entry |
        entry entry-defs [| def |
            def "kind" field "vocab" = [ ] [
                def "forgotten" field [
                    def def-key state delete-at
                ] [
                    def clone entry "seq" field swap "_seq"
                    set-field def def-key state set-at
                ] if
            ] if
        ] each
    ] each
    state ;

: state-defs ( state -- defs )
    values [ "_seq" field ] sort-by ;

: touched-keys ( entries -- keys )
    [ entry-defs ] map concat
    [ "kind" field "vocab" = not ] filter
    [ def-key ] map members ;

: absent-keys ( entries seq state -- keys )
    [ entries-up-to touched-keys ] dip keys diff ;

: error>string ( error -- string )
    unparse dup length 500 > [ 500 head "..." append ] when ;

:: result-entry ( def status error -- result )
    [ "vocab" def "vocab" field 2array ,
      "name" def "name" field 2array ,
      "kind" def "kind" field 2array ,
      "quality" def "quality" field 2array ,
      "status" status 2array ,
      "error" error 2array , ] { } make >hashtable ;

:: eval-in-vocab ( vocab source -- )
    vocab dup lookup-vocab [ drop ] [ create-vocab drop ] if
    "IN: " vocab append "\n" append source append eval( -- ) ;

:: define-lossy ( def -- )
    def "kind" field "word" = [
        "lossy source for non-word kind" throw
    ] unless
    def "effect" field :> effect
    def "source" field :> source
    effect [
        source dup first CHAR: [ = swap last CHAR: ] = and [
            "lossy body is not a quotation" throw
        ] unless
        def "vocab" field
        ": " def "name" field append " " append effect append
        " " append 1 source length 1 - source subseq append
        " ;" append
        eval-in-vocab
    ] [
        def "vocab" field "IN: " swap append "\n" append
        source append eval( -- quot ) :> body
        [ def "name" field def "vocab" field create-word
          body define ] with-compilation-unit
    ] if ;

:: forget-def ( def -- status error )
    def "kind" field "word" = [
        def "name" field def "vocab" field lookup-word dup [
            [ forget ] with-compilation-unit "forgotten" f
        ] [ drop "absent" f ] if
    ] [ "error" "cannot forget non-word kind" ] if ;

:: (apply-definition) ( def -- status error )
    def "kind" field "vocab" = [ "skipped" f ] [
        def "forgotten" field [ def forget-def ] [
            def "source" field string? [
                [ def "quality" field "lossy" =
                  [ def define-lossy ]
                  [ def "vocab" field def "source" field
                    eval-in-vocab ] if
                  "ok" f ]
                [ error>string "error" swap ] recover
            ] [ "error" "no source recorded" ] if
        ] if
    ] if ;

: apply-definition ( def -- result )
    dup (apply-definition) result-entry ;

! Pre-create word names so a definition replayed before the
! same-unit word it calls still parses.  Placeholders are
! replaced by the real definitions during replay.
: prepare-words ( defs -- )
    [ "kind" field "word" = ] filter
    [ dup "vocab" field dup lookup-vocab
      [ drop ] [ create-vocab drop ] if
      [ "name" field ] [ "vocab" field ] bi create-word drop ]
    each ;

:: replay-entries ( entries -- report )
    entries [ entry-defs ] map concat :> defs
    [ defs prepare-words ] with-compilation-unit
    defs [ apply-definition ] map :> results
    results [ "status" field "error" = ] filter :> errors
    [ "ok" errors empty? 2array ,
      "applied" results length errors length -
        results [ "status" field "skipped" = ] count - 2array ,
      "errors" errors 2array ,
      "results" results 2array , ] { } make >hashtable ;

:: (verify-chain) ( entries prev-hash prev-seq -- broken reason )
    entries empty? [ f f ] [
        entries first :> entry
        entry "prev" field prev-hash = not
        [ entry "seq" field "prev link mismatch" ] [
            entry "hash" field entry journal-entry-hash = not
            [ entry "seq" field "hash mismatch" ] [
                prev-seq [
                    entry "seq" field prev-seq 1 + = [
                        entries rest entry "hash" field
                        entry "seq" field (verify-chain)
                    ] [ entry "seq" field "sequence gap" ] if
                ] [
                    entries rest entry "hash" field
                    entry "seq" field (verify-chain)
                ] if
            ] if
        ] if
    ] if ;

! The head of a whole journal: seq 1 chained to genesis.
! An empty journal satisfies this vacuously.  A fragment cut
! from the middle of a journal does not, which is why the
! check is selectable (verify-journal-chain/fragment).
:: genesis-head? ( entries -- ? )
    entries empty? [ t ] [
        entries first dup "seq" field 1 =
        swap "prev" field journal-genesis-hash = and
    ] if ;

:: verify-entries ( entries genesis? -- report )
    entries dup empty? [ drop f ] [ first "prev" field ] if
    :> anchor
    entries anchor f (verify-chain) :> chain-reason :> broken
    entries genesis-head? :> genesis-ok
    broken [ broken chain-reason ] [
        genesis? genesis-ok not and [
            entries first "seq" field
            "head is not genesis (seq 1, prev genesis expected)"
        ] [ f f ] if
    ] if :> reason :> broken-seq
    entries dup empty? [ drop 0 journal-genesis-hash ]
    [ last dup "seq" field swap "hash" field ] if
    :> tail-hash :> tail-seq
    [ "ok" broken-seq not 2array ,
      "entries" entries length 2array ,
      "anchor" anchor 2array ,
      "genesis-ok" genesis-ok 2array ,
      "tail-seq" tail-seq 2array ,
      "tail-hash" tail-hash 2array ,
      "broken-seq" broken-seq 2array ,
      "reason" reason 2array , ] { } make >hashtable ;

:: actual-definition ( def -- actual )
    def "name" field def "vocab" field lookup-word :> word
    [ "vocab" def "vocab" field 2array ,
      "name" def "name" field 2array ,
      "exists" word >boolean 2array ,
      "effect" word dup
        [ stack-effect dup [ unparse ] when ] [ drop f ] if
        2array ,
      "body" word dup [ def>> unparse ] [ drop f ] if 2array ,
      "body-hash" word dup
        [ def>> unparse journal-hash-string ] [ drop f ] if
        2array , ] { } make
    >hashtable ;

: temp-base ( -- path )
    "/tmp/factor-journal-replay-"
    now timestamp>micros number>string append ;

:: run-replay-subprocess ( path seq probe -- report/f output stderr )
    temp-base :> base
    base ".factor" append :> script
    base ".out" append :> out-path
    base ".err" append :> err-path
    "USING: factor.journal.replay kernel ;\nIN: scratch\n"
    path unparse append " " append seq number>string append
    " " append probe unparse append
    " journal-replay-main\n" append
    script utf8 set-file-contents
    [ <process>
      vm-path "-roots=" current-directory get append script
      3array >>command +closed+ >>stdin
      out-path >>stdout err-path >>stderr
      60 seconds >>timeout run-process drop
      out-path utf8 file-contents :> output
      err-path utf8 file-contents :> errors
      output split-lines
      [ replay-marker head? ] find nip :> marker-line
      marker-line [
          marker-line replay-marker length tail json>
          output errors
      ] [ f output errors ] if ]
    [ script out-path err-path 3array
      [ dup file-exists? [ delete-file ] [ drop ] if ] each ]
    finally ;

:: compare-definition ( def actual error-keys -- report )
    def def-key error-keys member? :> replay-error?
    actual "exists" field :> exists?
    def "effect" field actual "effect" field = :> effect-ok?
    def "quality" field "lossy" = :> lossy?
    lossy? [
        actual "body-hash" field def "source-hash" field =
    ] [ t ] if :> body-ok?
    exists? effect-ok? and body-ok? and [ "match" ] [
        replay-error? [ "unreplayable" ] [
            exists? [ "mismatch" ] [ "missing" ] if
        ] if
    ] if :> status
    [ "vocab" def "vocab" field 2array ,
      "name" def "name" field 2array ,
      "kind" def "kind" field 2array ,
      "quality" def "quality" field 2array ,
      "route" def "route" field 2array ,
      "status" status 2array ,
      "effect" def "effect" field 2array ,
      "actual-effect" actual "effect" field 2array ,
      "source-checked" lossy? 2array ,
      "source-hash" def "source-hash" field 2array ,
      "actual-body-hash" actual "body-hash" field 2array , ] { } make
    >hashtable ;

:: reconstruct-report ( path seq probe -- report )
    path read-journal :> entries
    entries seq entries-up-to fold-state :> state
    state state-defs :> expected
    path seq probe run-replay-subprocess
        :> errors :> output :> sub
    sub [
        sub "errors" field
        [ [ "vocab" field ] [ "name" field ] bi ":" glue ]
        map :> error-keys
        expected sub "actual" field
        [ error-keys compare-definition ] 2map :> compared
        sub "absent" field :> absent
        compared [ "status" field "match" = ] all?
        absent [ "exists" field not ] all? and
        sub "errors" field empty? and :> ok
        output split-lines
        [ replay-marker head? not ] filter "\n" join :> probe-out
        [ "ok" ok 2array ,
          "seq" seq 2array ,
          "definitions" compared 2array ,
          "absent" absent 2array ,
          "replay-errors" sub "errors" field 2array ,
          "probe-output" probe-out 2array ,
          "probe-error" sub "probe-error" field 2array ,
          "stderr" errors 2array , ] { } make >hashtable
    ] [
        [ "ok" f 2array ,
          "seq" seq 2array ,
          "definitions" { } 2array ,
          "absent" { } 2array ,
          "replay-errors" { } 2array ,
          "probe-output" output 2array ,
          "probe-error" "subprocess produced no report" 2array ,
          "stderr" errors 2array , ] { } make >hashtable
    ] if ;

:: absent-entry ( key -- assoc )
    key ":" split1 lookup-word >boolean :> exists
    [ "key" key 2array , "exists" exists 2array , ] { } make >hashtable ;

PRIVATE>

: read-journal ( path -- entries )
    utf8 file-lines [ empty? not ] filter [ json> ] map ;

! Verify hash-chain linkage and recompute every entry hash.
! The head must be seq 1 chained to genesis, so truncating
! the head is detected; gaps, broken links and altered
! entries are too, at the first broken sequence number.
! The report also carries tail-seq / tail-hash: the pair an
! external anchor records (see verify-journal-anchored).
! Recomputing every hash after an alteration still passes
! this check alone -- the chain is tamper evidence, not
! cryptography -- so whole journals should also be checked
! against an anchor kept outside the journal.
: verify-journal-chain ( path -- report )
    read-journal t verify-entries ;

! Like verify-journal-chain, but for a fragment cut from
! the middle of a journal: the first entry's prev is taken
! as the anchor and the head is not checked against
! genesis, so a truncated head is not detected.  Use only
! when the file is known to be a fragment.
: verify-journal-chain/fragment ( path -- report )
    read-journal f verify-entries ;

! The anchor pair for a journal file as it stands: entry
! count, tail seq and tail hash.  Recording this outside
! the journal (a ledger hash chain, a published file) fixes
! the whole history up to tail-seq, because the tail hash
! commits to every earlier entry through the prev chain.
:: journal-anchor ( path -- anchor )
    path read-journal :> entries
    entries dup empty? [ drop 0 journal-genesis-hash ]
    [ last dup "seq" field swap "hash" field ] if
    :> tail-hash :> tail-seq
    [ "entries" entries length 2array ,
      "tail-seq" tail-seq 2array ,
      "tail-hash" tail-hash 2array , ] { } make >hashtable ;

! Verify a journal against an anchor recorded earlier
! outside it: the entry at anchor-seq must still carry
! anchor-tail-hash.  This detects what chain verification
! alone cannot -- a forged entry appended with a correctly
! recomputed hash, and any alteration followed by
! recomputing every later hash -- for the anchored prefix.
! Entries after anchor-seq are the unanchored interval:
! reported, not vouched for.  The report is the chain
! report plus anchor-ok, anchored-through (the seq the
! anchor vouches for, f when it does not match) and
! unanchored-entries; ok requires both chain and anchor.
:: verify-journal-anchored ( path anchor-seq anchor-tail-hash -- report )
    path read-journal :> entries
    entries t verify-entries :> report
    anchor-seq 0 = [
        anchor-tail-hash journal-genesis-hash =
    ] [
        entries [ "seq" field anchor-seq = ] find nip
        dup [ "hash" field anchor-tail-hash = ] [ drop f ] if
    ] if :> anchor-ok
    report "ok" field anchor-ok and report "ok" set-field drop
    anchor-ok report "anchor-ok" set-field drop
    anchor-ok [ anchor-seq ] [ f ] if
    report "anchored-through" set-field drop
    entries length anchor-ok [ anchor-seq ] [ 0 ] if -
    report "unanchored-entries" set-field drop
    report ;

! Exact form: the journal must end exactly at the anchor.
! A forged entry appended with a correctly recomputed hash
! passes chain verification and sits in the unanchored
! interval of verify-journal-anchored; here it fails,
! because the tail no longer is the anchored tail.  Use
! when the journal is not expected to have grown since the
! anchor was recorded (a milestone check); for a journal
! still being written, the unanchored interval is normal
! and verify-journal-anchored is the right form.
:: verify-journal-anchored/exact ( path anchor-seq anchor-tail-hash -- report )
    path anchor-seq anchor-tail-hash verify-journal-anchored
    :> report
    report "ok" field
    report "unanchored-entries" field 0 = and
    report "ok" set-field drop
    report ;

: journal-state-at ( entries seq -- state )
    entries-up-to fold-state ;

! Replay the journal prefix in the current image.  This
! changes definitions; reconstruct-journal does the same
! in a subprocess when the current image must stay untouched.
: replay-journal-prefix ( path seq -- report )
    [ read-journal ] dip entries-up-to replay-entries ;

! Subprocess entry point: replay the prefix in this fresh
! image, optionally evaluate a probe, and print one JSON
! report line for the parent to compare.
:: journal-replay-main ( path seq probe -- )
    path read-journal :> entries
    entries seq entries-up-to :> prefix
    prefix fold-state :> state
    prefix replay-entries :> replay
    probe [
        [ probe eval( -- ) f ] [ error>string ] recover
    ] [ f ] if :> probe-error
    [ "errors" replay "errors" field 2array ,
      "actual" state state-defs [ actual-definition ] map 2array ,
      "absent" entries seq state absent-keys
        [ absent-entry ] map 2array ,
      "probe-error" probe-error 2array , ] { } make >hashtable
    >json replay-marker swap append print flush ;

! Reconstruction check: replay the prefix into a fresh
! Factor subprocess and compare the resulting definitions
! with the state the journal records at seq.  Lossy entries
! are checked by body hash; exact/slice/slice-parser entries by existence
! and effect, with source-checked=f, because their recorded
! source is definition text, not a body rendering.
: reconstruct-journal ( path seq -- report )
    f reconstruct-report ;

! Branching probe: replay the prefix in a subprocess and
! evaluate probe source there.  The current image and the
! journal are untouched; probe output is in the report.
: journal-branch-probe ( path seq probe -- report )
    reconstruct-report ;

! Definition-level rollback: restore the state at seq in the
! current image.  Definitions touched after seq and absent
! at seq are forgotten; definitions present at seq are
! redefined from their recorded sources, in recorded order.
! Definitions the journal never touched are left alone.
! History is not rewritten: the rollback itself is recorded
! as new journal entries with explicit provenance
! "rollback", starting the journal on path if needed and
! restoring the previous recording state afterwards.
! Refuses to run on a broken chain.
:: rollback-journal-to ( path seq -- report )
    path verify-journal-chain "ok" field [
        "journal: refusing rollback, chain is broken" throw
    ] unless
    path read-journal :> entries
    entries seq journal-state-at :> state
    state state-defs :> defs
    entries seq entries-after fold-state values
    [ def-key state key? not ] filter :> forget-defs
    entries [ "seq" field ] map supremum :> max-before
    default-journal :> old-journal
    old-journal >boolean :> was-active
    old-journal [ path>> ] [ f ] if* :> old-path
    journal-provenance get :> old-provenance
    journal-suppressed? get :> old-suppressed
    was-active old-path path = and [ ] [ path start-journal ] if
    "rollback" set-journal-provenance
    f set-journal-suppressed
    [ defs [ dup "name" field swap "vocab" field
             lookup-word not ] filter prepare-words ]
    with-compilation-unit
    defs [ apply-definition ] map :> define-results
    forget-defs
    [ clone t swap "forgotten" set-field apply-definition ]
    map :> forget-results
    was-active [
        old-path path = [ ] [ old-path start-journal ] if
        old-provenance set-journal-provenance
        old-suppressed set-journal-suppressed
    ] [ stop-journal ] if
    define-results forget-results append :> results
    results [ "status" field "error" = ] filter :> errors
    path read-journal [ "seq" field max-before > ] filter
    :> added
    [ "ok" errors empty? 2array ,
      "seq" seq 2array ,
      "restored" define-results
        [ "status" field "ok" = ] count 2array ,
      "forgotten" forget-results
        [ "status" field "forgotten" = ] count 2array ,
      "errors" errors 2array ,
      "results" results 2array ,
      "journal-seqs" added [ "seq" field ] map 2array ,
      "journal-provenances"
        added [ "provenance" field ] map 2array ,
      "chain-ok" path verify-journal-chain "ok" field 2array , ] { } make
    >hashtable ;
