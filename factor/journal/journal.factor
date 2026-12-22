! Definition journal (J1 prototype).
! One observer on compiler.units definition-observers records each
! compilation unit that touches project vocabularies as one JSON
! line in an append-only file, hash-chained to the previous entry.
! Non-project definitions are summarized as counts per vocabulary.
! Provenance is explicit when a mark is set (set-journal-provenance,
! with-journal-provenance, the agent entry points, verification),
! and otherwise inferred per definition from its location:
! a file location means "file", none means "listener".
! See journal-docs.factor for the contract and its limits.
USING: accessors arrays assocs calendar calendar.format classes
classes.tuple combinators compiler.units continuations definitions effects
eval formatting generic hashtables io io.encodings.utf8 io.files
io.files.info json kernel math math.parser namespaces parser prettyprint
sequences sets splitting strings vocabs words ;
IN: factor.journal

SYMBOL: journal-path
SYMBOL: journal-seq
SYMBOL: journal-prev-hash
SYMBOL: journal-suppressed?
SYMBOL: journal-provenance
SYMBOL: journal-project-prefixes
SYMBOL: journal-errors
SYMBOL: journal-observer-instance

TUPLE: journal-observer ;

DEFER: journal-hash-string

<PRIVATE

CONSTANT: genesis-hash "0000000000000000"

! FNV-1a 64-bit over codepoints. Tamper evidence for the chain,
! not a cryptographic hash.
! FNV-1a: hash = (hash xor byte) * prime, masked to 64 bits.
: fnv1a ( string -- hash )
    0xcbf29ce484222325
    [ bitxor 1099511628211 * 0xffffffffffffffff bitand ] reduce ;

: project-vocab? ( vocab-name -- ? )
    journal-project-prefixes get
    [ head? ] with any? ;

: definition-vocab-name ( def -- name/f )
    dup word? [ vocabulary>> ]
    [ dup vocab? [ name>> ] [ drop f ] if ] if ;

: project-definition? ( def -- ? )
    definition-vocab-name dup [ project-vocab? ] [ drop f ] if ;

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

! Provenance inference (limit 2, design B): a definition with
! a file location was loaded from a file; one without was made
! at the listener (eval / runtime define clear the location,
! measured).  An explicit mark always overrides inference.
: inferred-provenance ( def -- provenance )
    where [ "file" ] [ "listener" ] if ;

! Entry-level provenance: the explicit mark, else the single
! inferred value over the unit, else "mixed".  Vocabulary
! objects are excluded from inference when anything else is
! present: a vocab's location is where it was first defined,
! not how this unit entered, so it inherits the unit value.
:: entry-provenance ( defs -- provenance quality )
    journal-provenance get dup [ "explicit" ] [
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

! Source slice: from the definition's line until a line that is
! exactly ";" or ends with " ;". A heuristic; quality is marked.
:: file-slice ( path line -- string/f )
    path file-exists? [
        path utf8 file-lines line 1 - tail
        dup [ ";" tail? ] find drop 1 + head "\n" join
    ] [ f ] if ;

: where-slice ( def -- string/f )
    where dup [
        first2 file-slice
    ] [ drop f ] if ;

! Returns source, route, quality. Routes in decreasing fidelity:
! lean-source (V:/V:: capture), file slice via where, prettyprint.
: definition-source ( def -- source/f route quality )
    dup word? [
        dup "lean-source" word-prop dup [
            nip "lean-source" "exact"
        ] [
            drop dup where-slice dup [
                nip "file" "slice"
            ] [
                drop def>> unparse "prettyprint" "lossy"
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

! The note is part of the hashed canonical form only when
! present, so entries written before note entries existed
! still recompute to their recorded hash.
:: canonical ( seq time prev provenance quality defs summary note -- string )
    seq number>string time prev provenance 4array
    quality 1array append
    defs [ { [ "vocab" of ] [ "name" of ] [ "provenance" of ]
             [ "source-hash" of "" or ] } cleave
           4array ":" join ]
        map ";" join
    summary >json 2array append
    note [ note >json suffix ] when
    "|" join ;

: next-seq ( -- n ) journal-seq [ 1 + ] change-global journal-seq get ;

: record-error ( error -- )
    journal-errors get push ;

: append-entry ( entry -- )
    >json "\n" append
    journal-path get utf8 [ write ] with-file-appender ;

:: build-entry ( defs summary provenance quality note -- entry )
    next-seq :> seq
    now timestamp>rfc3339 :> time
    journal-prev-hash get :> prev
    seq time prev provenance quality defs summary note canonical
        journal-hash-string :> hash
    hash journal-prev-hash set-global
    { "seq" "time" "prev" "hash" "provenance"
      "provenance-quality" "suppressed" "definitions" "summary" }
    seq time prev hash 4array
    provenance quality journal-suppressed? get >boolean 3array
    defs summary 2array append append zip >hashtable :> entry
    note [ note "note" entry set-at ] when
    entry ;

:: record-unit ( set -- )
    set members :> defs
    defs [ project-definition? ] partition :> others :> project
    defs entry-provenance :> quality :> provenance
    project [ provenance quality definition-entry ] map :> entries
    others summary-entry :> summary
    entries empty? summary empty? and [ ] [
        entries summary provenance quality f
        build-entry append-entry
    ] if ;

M: journal-observer definitions-changed ( set obj -- )
    drop [ record-unit ] [ nip record-error ] recover ;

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

! Recompute an entry's chain hash from its recorded fields.
! factor.journal.replay uses this to verify chain integrity:
! an entry whose stored hash differs was altered after writing
! (or written by a version with a different canonical form).
:: journal-entry-hash ( entry -- hash )
    entry "seq" of entry "time" of entry "prev" of
    entry "provenance" of entry "provenance-quality" of
    entry "definitions" of entry "summary" of
    entry "note" of
    canonical journal-hash-string ;

: start-journal ( path -- )
    dup resume-state journal-prev-hash set-global
    journal-seq set-global
    journal-path set-global
    f journal-provenance set-global
    f journal-suppressed? set-global
    V{ } clone journal-errors set-global
    { "music" "factor." } journal-project-prefixes set-global
    journal-observer-instance get [
        journal-observer new
        dup journal-observer-instance set-global
        add-definition-observer
    ] unless ;

: stop-journal ( -- )
    journal-observer-instance get dup [
        remove-definition-observer
        f journal-observer-instance set-global
    ] [ drop ] if ;

! Mark definitions made inside quot as verification-derived:
! they are recorded with suppressed=t, not dropped.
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
: set-journal-provenance ( provenance/f -- )
    journal-provenance set-global ;

: set-journal-suppressed ( ? -- )
    journal-suppressed? set-global ;

! Agent entry points: definitions an agent proposes enter
! through here and are recorded with explicit provenance
! "agent", never inferred.  A later proposal gate (G) can
! wrap these same entries.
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

! Record a note entry: an explicit-provenance journal entry
! with no definitions, carrying an assoc note (JSON values).
! The agent proposal gate (factor.journal.gate) records each
! proposal and its verdict this way, accepted or rejected,
! so the journal holds the decision beside the definitions
! it admitted.  Returns the entry sequence number, or f
! when no journal is running.
:: record-journal-note ( note provenance -- seq/f )
    journal-observer-instance get [
        { } { } provenance "explicit" note build-entry :> entry
        entry append-entry
        entry "seq" of
    ] [ f ] if ;
