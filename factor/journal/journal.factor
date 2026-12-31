! Definition journal (J1 prototype, tuple-ised at limit 4).
! One observer on compiler.units definition-observers dispatches
! each compilation unit to every active journal object; each
! journal appends one JSON line per unit that touches its
! project vocabularies to its own append-only file, hash-chained
! to its previous entry.  Non-project definitions are summarized
! as counts per vocabulary.  A per-journal lock serializes entry
! building and appending, so concurrent record calls (notes from
! threads, an observer record racing a note) cannot interleave
! lines or fork the hash chain.  Provenance is explicit when a
! mark is set (set-journal-provenance, with-journal-provenance,
! the agent entry points, verification), and otherwise inferred
! per definition from its location: a file location means
! "file", none means "listener".  The global API (start-journal
! and friends) drives a default journal for compatibility.
! See journal-docs.factor for the contract and its limits.
USING: accessors arrays assocs calendar calendar.format classes
classes.tuple combinators compiler.units concurrency.locks
continuations definitions effects eval factor.journal.slice
formatting generic hashtables io io.encodings.utf8 io.files
io.files.info json kernel math math.parser namespaces parser
prettyprint sequences sets splitting strings vocabs words ;
IN: factor.journal

! Compatibility mirrors of the default journal, kept for the
! consumers that read them directly (verify reads
! journal-project-prefixes and sets the provenance/suppression
! marks; tests read journal-errors).  journal-provenance and
! journal-suppressed? are not mere mirrors: they are the global
! marks themselves (see effective-provenance below).
SYMBOL: journal-path
SYMBOL: journal-seq
SYMBOL: journal-prev-hash
SYMBOL: journal-suppressed?
SYMBOL: journal-provenance
SYMBOL: journal-project-prefixes
SYMBOL: journal-errors
SYMBOL: journal-observer-instance

! One journal: its file, chain state (seq, prev-hash), the
! vocabulary name prefixes it records in full, its observer
! errors, the lock serializing its writes, its own provenance
! and suppression marks (f / f when unset), and whether it is
! currently recording.
TUPLE: journal path seq prev-hash prefixes errors lock
    provenance suppressed? active? ;

TUPLE: journal-observer ;

DEFER: journal-hash-string

<PRIVATE

SYMBOL: active-journal-registry
SYMBOL: journal-registry-lock
SYMBOL: default-journal-instance

active-journal-registry [ V{ } clone ] initialize
journal-registry-lock [ <reentrant-lock> ] initialize

CONSTANT: genesis-hash "0000000000000000"

! FNV-1a 64-bit over codepoints. Tamper evidence for the chain,
! not a cryptographic hash.
! FNV-1a: hash = (hash xor byte) * prime, masked to 64 bits.
: fnv1a ( string -- hash )
    0xcbf29ce484222325
    [ bitxor 1099511628211 * 0xffffffffffffffff bitand ] reduce ;

:: project-vocab? ( journal vocab-name -- ? )
    journal prefixes>> [ vocab-name swap head? ] any? ;

: definition-vocab-name ( def -- name/f )
    dup word? [ vocabulary>> ]
    [ dup vocab? [ name>> ] [ drop f ] if ] if ;

:: project-definition? ( journal def -- ? )
    def definition-vocab-name dup
    [ journal swap project-vocab? ] [ drop f ] if ;

: definition-kind ( def -- kind )
    {
        { [ dup generic? ] [ drop "generic" ] }
        { [ dup method? ] [ drop "method" ] }
        { [ dup word? ] [ drop "word" ] }
        { [ dup tuple-class? ] [ drop "tuple" ] }
        { [ dup class? ] [ drop "class" ] }
        { [ dup vocab? ] [ drop "vocab" ] }
        [ class-of name>> ]
    } cond ;

: definition-name ( def -- name )
    dup word? [ name>> ]
    [ dup vocab? [ name>> ] [ unparse ] if ] if ;

: forgotten? ( def -- ? )
    dup word? [
        [ name>> ] [ vocabulary>> lookup-vocab vocab-words [ name>> ] map ]
        bi member? not
    ] [ drop f ] if ;

: effect-string ( def -- string/f )
    dup word? [ stack-effect dup [ unparse ] when ]
    [ drop f ] if ;

! Marks (limit 4 decision): provenance and suppression describe
! how a definition entered the image, not which journal records
! it, so the marks set through the global API (verification,
! the agent entry points, set-journal-provenance) are global and
! apply to every active journal.  A journal may also carry its
! own marks: its provenance mark overrides the global one for
! that journal only, and its suppression mark suppresses that
! journal in addition to the global mark.  With no mark at all,
! provenance is inferred per definition (below).
:: effective-provenance ( journal -- provenance/f )
    journal provenance>> journal-provenance get or ;

:: effective-suppressed? ( journal -- ? )
    journal suppressed?>> journal-suppressed? get or >boolean ;

! Provenance inference (limit 2, design B): a definition with
! a file location was loaded from a file; one without was made
! at the listener (eval / runtime define clear the location,
! measured).  An explicit mark always overrides inference.
: inferred-provenance ( def -- provenance )
    where [ "file" ] [ "listener" ] if ;

! Entry-level provenance: the effective mark, else the single
! inferred value over the unit, else "mixed".  Vocabulary
! objects are excluded from inference when anything else is
! present: a vocab's location is where it was first defined,
! not how this unit entered, so it inherits the unit value.
:: entry-provenance ( journal defs -- provenance quality )
    journal effective-provenance dup [ "explicit" ] [
        drop defs [ vocab? not ] filter
        dup empty? [ drop defs ] when
        [ inferred-provenance ] map members :> values
        values length 1 = [ values first ] [ "mixed" ] if
        "inferred"
    ] if ;

:: definition-provenance ( def provenance quality -- provenance quality )
    def vocab? quality "explicit" = or
    [ provenance quality ]
    [ def inferred-provenance "inferred" ] if ;

! Parser slice (limit 3): factor.journal.slice lexes the
! definition's file and cuts the exact range of the form
! starting on its where line with its name, so several
! definitions on one line and ";" inside strings or
! comments slice correctly.  f when the file is gone, the
! scan fails (raw-text forms it cannot bound), or no form
! matches; the heuristic below then takes over.
:: parser-slice ( def -- string/f )
    def where dup [
        first2 :> line :> path
        path file-exists? [
            path utf8 file-contents def name>> line
            source-definition-at?
            [ text>> ] [ f ] if*
        ] [ f ] if
    ] [ drop f ] if ;

! Fallback slice: from the definition's line until a line
! that is exactly ";" or ends with " ;".  A heuristic;
! quality is marked.
:: file-slice ( path line -- string/f )
    path file-exists? [
        path utf8 file-lines line 1 - tail
        dup [ ";" tail? ] find drop 1 + head "\n" join
    ] [ f ] if ;

: where-slice ( def -- string/f )
    where dup [
        first2 file-slice
    ] [ drop f ] if ;

! Returns source, route, quality.  Routes in decreasing
! fidelity: lean-source (V:/V:: capture, exact), slice-parser
! (exact range from factor.journal.slice), file (heuristic
! line slice via where, quality slice; the route/quality of
! entries recorded before limit 3), prettyprint (lossy).
: definition-source ( def -- source/f route quality )
    dup word? [
        dup "lean-source" word-prop dup [
            nip "lean-source" "exact"
        ] [
            drop dup parser-slice dup [
                nip "slice-parser" "slice-parser"
            ] [
                drop dup where-slice dup [
                    nip "file" "slice"
                ] [
                    drop def>> unparse "prettyprint" "lossy"
                ] if
            ] if
        ] if
    ] [ drop f "none" "none" ] if ;

:: definition-entry ( def unit-provenance unit-quality -- assoc )
    def definition-source :> quality :> route :> source
    def unit-provenance unit-quality definition-provenance
        :> prov-quality :> provenance
    { "vocab" "name" "kind" "forgotten" "effect" "source"
      "source-hash" "route" "quality" "provenance"
      "provenance-quality" }
    def definition-vocab-name def definition-name
    def definition-kind def forgotten? 4array
    def effect-string source
    source [ journal-hash-string ] [ f ] if* route 4array
    quality provenance prov-quality 3array
    append append zip >hashtable ;

:: summary-entry ( defs -- assoc )
    H{ } clone :> counts
    defs [ definition-vocab-name ] map [ ] filter
    [ counts inc-at ] each
    counts >alist [ first2 2array ] map ;

! Canonical form, version 1 (entries without a hash-version
! field): seq, time, prev, provenance and quality, each
! definition's vocab/name/provenance/source-hash, the summary,
! and the note when present.  The note is included only when
! present, so entries written before note entries existed
! still recompute to their recorded hash.  Kept so journals
! written before version 2 verify unchanged; no migration.
:: canonical-v1 ( seq time prev provenance quality defs summary note -- string )
    seq number>string time prev provenance 4array
    quality 1array append
    defs [ { [ "vocab" of ] [ "name" of ] [ "provenance" of ]
             [ "source-hash" of "" or ] } cleave
           4array ":" join ]
        map ";" join
    summary >json 2array append
    note [ note >json suffix ] when
    "|" join ;

! Definition fields covered by canonical form version 2, in
! order.  Source body and stack effect are included (version 1
! covered only source-hash, so rewriting the body or effect
! while keeping source-hash went undetected -- self-check
! 2027-01-01, sample 07).
CONSTANT: definition-hash-fields
    { "vocab" "name" "kind" "forgotten" "effect" "source"
      "source-hash" "route" "quality" "provenance"
      "provenance-quality" }

:: definition-canonical ( def -- string )
    definition-hash-fields [ def swap of ] map >json ;

! Canonical form, version 2 (hash-version 2 entries): like
! version 1, plus the suppressed flag (flipping it was
! undetected under version 1 -- sample 08) and every
! definition field above, JSON-encoded so field boundaries
! cannot be forged by separator characters in source text.
:: canonical-v2 ( seq time prev provenance quality suppressed defs summary note -- string )
    "v2" seq number>string time prev 4array
    provenance quality suppressed >json 3array append
    defs [ definition-canonical ] map >json
    summary >json note >json 3array append
    "|" join ;

:: record-error ( journal error -- )
    journal lock>> [ error journal errors>> push ] with-lock ;

:: append-entry ( journal entry -- )
    entry >json "\n" append
    journal path>> utf8 [ write ] with-file-appender ;

! Build the next entry from the journal's chain state without
! committing it: seq and prev-hash advance only after the line
! is appended (in (record-entry)), so a failed append leaves
! the chain state untouched and the next entry reuses the
! sequence number instead of pointing at an unwritten hash.
:: build-entry ( journal defs summary provenance quality note -- entry )
    journal seq>> 1 + :> seq
    now timestamp>rfc3339 :> time
    journal prev-hash>> :> prev
    journal effective-suppressed? :> suppressed
    seq time prev provenance quality suppressed defs summary note
        canonical-v2 journal-hash-string :> hash
    { "seq" "time" "prev" "hash" "hash-version" "provenance"
      "provenance-quality" "suppressed" "definitions" "summary" }
    seq time prev hash 4array 2 suffix
    provenance quality suppressed 3array
    defs summary 2array append append zip >hashtable :> entry
    note [ note "note" entry set-at ] when
    entry ;

! The write lock: building (sequence, previous hash, entry
! hash) and appending the line are one critical section per
! journal, so concurrent writers -- note calls from threads,
! an observer record racing a note -- produce intact lines in
! a valid chain.  Definition-entry building (source slicing
! and friends) happens outside the lock in record-unit; only
! the chain-critical part is serialized.  The lock is
! reentrant, so a definition made while recording (which
! re-enters through the observer on the same thread) does not
! self-deadlock.
:: (record-entry) ( journal defs summary provenance quality note -- seq )
    journal lock>> [
        journal defs summary provenance quality note
        build-entry :> entry
        journal entry append-entry
        journal entry "seq" of >>seq drop
        journal entry "hash" of >>prev-hash drop
        journal default-journal-instance get eq? [
            journal seq>> journal-seq set-global
            journal prev-hash>> journal-prev-hash set-global
        ] when
        entry "seq" of
    ] with-lock ;

:: record-unit ( journal set -- )
    set members :> defs
    defs [ journal swap project-definition? ] partition
        :> others :> project
    journal defs entry-provenance :> quality :> provenance
    project [ provenance quality definition-entry ] map :> entries
    others summary-entry :> summary
    entries empty? summary empty? and [ ] [
        journal entries summary provenance quality f
        (record-entry) drop
    ] if ;

! Observer dispatch: one observer for the whole image, fanning
! each unit out to a snapshot of the active journals.  A
! failure in one journal is recorded in that journal's errors
! and neither breaks the compilation unit nor starves the
! other journals.
:: dispatch-unit ( set -- )
    journal-registry-lock get
    [ active-journal-registry get clone ] with-lock
    [| journal |
        [ journal set record-unit ]
        [ journal swap record-error ] recover
    ] each ;

M: journal-observer definitions-changed ( set obj -- )
    drop dispatch-unit ;

! The single observer is registered while at least one journal
! is active.  Callers hold the registry lock.
: ensure-observer ( -- )
    journal-observer-instance get [
        journal-observer new
        dup journal-observer-instance set-global
        add-definition-observer
    ] unless ;

: maybe-remove-observer ( -- )
    active-journal-registry get empty? [
        journal-observer-instance get dup [
            remove-definition-observer
            f journal-observer-instance set-global
        ] [ drop ] if
    ] when ;

! Resume state from an existing journal file: the last entry's
! sequence and hash, so the chain continues across sessions.
! A missing or empty file starts from genesis.  A tail that
! does not parse, or lacks an integer seq and a string hash,
! is refused with an error: silently restarting from genesis
! would fork the chain and hide the corruption.
:: resume-state ( path -- seq prev-hash )
    path file-exists? [
        path utf8 file-lines [ empty? not ] filter :> lines
        lines empty? [ 0 genesis-hash ] [
            [ lines last json> ] [ drop f ] recover :> entry
            entry assoc? [
                entry "seq" of :> seq
                entry "hash" of :> hash
                seq integer? hash string? and
                [ seq hash ]
                [ "journal: refusing to resume " path append
                  ": last entry lacks integer seq / string hash"
                  append throw ] if
            ] [
                "journal: refusing to resume " path append
                ": last line is not a JSON entry" append throw
            ] if
        ] if
    ] [ 0 genesis-hash ] if ;

PRIVATE>

! FNV-1a 64-bit hex digest; shared with factor.journal.verify
! for its cache keys.  Tamper evidence, not cryptography.
: journal-hash-string ( string -- hex )
    fnv1a "%016x" sprintf ;

! The prev value of a journal's first entry.  Chain
! verification (factor.journal.replay) checks the head
! against it, so truncating the head is detected unless the
! whole chain is renumbered and recomputed -- which only an
! anchor kept outside the journal catches.
: journal-genesis-hash ( -- hash ) genesis-hash ;

! Recompute an entry's chain hash from its recorded fields.
! factor.journal.replay uses this to verify chain integrity:
! an entry whose stored hash differs was altered after writing
! (or written by a version with a different canonical form).
! The canonical form is chosen by the entry's hash-version:
! 2 for current entries, version 1 for entries without the
! field, so pre-version-2 journals verify as written and need
! no migration; new entries appended to such a journal are
! version 2 and chain onto the old tail.  Removing or
! changing hash-version on a version 2 entry recomputes under
! the wrong form and mismatches, unless every later hash is
! also recomputed (the known FNV-1a limit).
:: journal-entry-hash ( entry -- hash )
    entry "hash-version" of 2 = [
        entry "seq" of entry "time" of entry "prev" of
        entry "provenance" of entry "provenance-quality" of
        entry "suppressed" of >boolean
        entry "definitions" of entry "summary" of
        entry "note" of
        canonical-v2
    ] [
        entry "seq" of entry "time" of entry "prev" of
        entry "provenance" of entry "provenance-quality" of
        entry "definitions" of entry "summary" of
        entry "note" of
        canonical-v1
    ] if journal-hash-string ;

: default-journal-prefixes ( -- prefixes )
    { "music" "factor." } ;

! Create a journal object for path, recording vocabularies
! whose names start with one of prefixes in full and
! summarizing the rest.  The chain resumes from the file's
! last entry (a corrupt tail is refused).  The journal does
! not record until journal-start.
:: <journal> ( path prefixes -- journal )
    path resume-state :> prev-hash :> seq
    path seq prev-hash prefixes V{ } clone <reentrant-lock>
    f f f journal boa ;

! Start recording: the observer dispatches every compilation
! unit to this journal as well as to any others already active.
! Starting an already-active journal is a no-op.
:: journal-start ( journal -- )
    journal-registry-lock get [
        journal active?>> [
            journal t >>active? drop
            journal active-journal-registry get push
            ensure-observer
        ] unless
    ] with-lock ;

! Stop recording in this journal; other journals are
! unaffected.  Stopping an inactive journal is a no-op.  The
! chain state stays in the object, so journal-start resumes
! where it left off (and <journal> on the same path resumes
! from the file).
:: journal-stop ( journal -- )
    journal-registry-lock get [
        journal active?>> [
            journal f >>active? drop
            journal active-journal-registry get remove-eq! drop
            maybe-remove-observer
        ] when
    ] with-lock ;

: active-journals ( -- journals )
    journal-registry-lock get
    [ active-journal-registry get clone ] with-lock ;

: default-journal ( -- journal/f )
    default-journal-instance get ;

! This journal's own marks.  A provenance mark overrides the
! global mark for this journal only; f clears it and the
! global mark (or inference) applies again.  A suppression
! mark suppresses this journal in addition to the global one.
:: journal-set-provenance ( journal prov -- )
    journal prov >>provenance drop ;

:: journal-set-suppressed ( journal ? -- )
    journal ? >>suppressed? drop ;

:: journal-with-provenance ( journal provenance quot -- )
    journal provenance>> :> old
    journal provenance >>provenance drop
    [ quot call ] [ journal old >>provenance drop ] finally ; inline

:: journal-with-suppressed ( journal quot -- )
    journal suppressed?>> :> old
    journal t >>suppressed? drop
    [ quot call ] [ journal old >>suppressed? drop ] finally ; inline

! Record a note entry in this journal: an explicit-provenance
! entry with no definitions, carrying an assoc note (JSON
! values).  Returns the entry sequence number, or f when the
! journal is not active.  Safe to call concurrently from
! threads; the journal's write lock serializes the chain.
:: journal-record-note ( journal note provenance -- seq/f )
    journal active?>> [
        journal { } { } provenance "explicit" note (record-entry)
    ] [ f ] if ;

! --- Default-journal wrapper (the original global API) ---

! Start the default journal on path with the default prefixes,
! replacing any previous default journal (other journals keep
! recording).  Clears the global provenance and suppression
! marks, as before.  A corrupt tail is refused before any
! state changes, leaving the previous default untouched.
:: start-journal ( path -- )
    path default-journal-prefixes <journal> :> journal
    default-journal [ journal-stop ] when*
    journal default-journal-instance set-global
    journal path>> journal-path set-global
    journal seq>> journal-seq set-global
    journal prev-hash>> journal-prev-hash set-global
    journal prefixes>> journal-project-prefixes set-global
    journal errors>> journal-errors set-global
    f journal-provenance set-global
    f journal-suppressed? set-global
    journal journal-start ;

! Stop the default journal.  Other active journals keep
! recording; the compatibility mirrors keep pointing at the
! stopped default, as the globals did before.
: stop-journal ( -- )
    default-journal [ journal-stop ] when*
    f default-journal-instance set-global ;

! Mark definitions made inside quot as verification-derived:
! they are recorded with suppressed=t, not dropped.  The mark
! is global: it applies to every active journal that does not
! need its own say (suppression is additive per journal).
:: with-journal-suppressed ( quot -- )
    journal-suppressed? get-global :> old
    t journal-suppressed? set-global
    [ quot call ] [ old journal-suppressed? set-global ] finally ; inline

:: with-journal-provenance ( provenance quot -- )
    journal-provenance get-global :> old
    provenance journal-provenance set-global
    [ quot call ] [ old journal-provenance set-global ] finally ; inline

! Provenance and suppression are global marks, set before the
! compilation unit that defines: a definition inside a quotation
! is parsed before any runtime combinator runs, so with- forms
! only cover runtime definition (eval, run-file and friends).
! With no mark set, provenance is inferred per definition from
! its location (file / listener) and recorded as inferred;
! an explicit mark overrides inference.  Passing f to
! set-journal-provenance clears the mark and resumes inference.
! A journal's own mark (journal-set-provenance) overrides the
! global one for that journal.
: set-journal-provenance ( provenance/f -- )
    journal-provenance set-global ;

: set-journal-suppressed ( ? -- )
    journal-suppressed? set-global ;

! Agent entry points: definitions an agent proposes enter
! through here and are recorded with explicit provenance
! "agent", never inferred.  A later proposal gate (G) can
! wrap these same entries.  The mark is global, so every
! active journal records agent definitions as agent (unless
! it carries its own provenance mark).
: with-agent-provenance ( quot -- )
    "agent" swap with-journal-provenance ; inline

:: agent-run-file ( path -- )
    journal-provenance get-global :> old
    "agent" journal-provenance set-global
    [ path run-file ]
    [ old journal-provenance set-global ] finally ;

:: agent-define ( source -- )
    journal-provenance get-global :> old
    "agent" journal-provenance set-global
    [ source eval( -- ) ]
    [ old journal-provenance set-global ] finally ;

! Record a note entry in the default journal: an
! explicit-provenance journal entry with no definitions,
! carrying an assoc note (JSON values).  The agent proposal
! gate (factor.journal.gate) records each proposal and its
! verdict this way, accepted or rejected, so the journal
! holds the decision beside the definitions it admitted.
! Returns the entry sequence number, or f when no default
! journal is running.
:: record-journal-note ( note provenance -- seq/f )
    default-journal dup [
        note provenance journal-record-note
    ] [ drop f ] if ;
