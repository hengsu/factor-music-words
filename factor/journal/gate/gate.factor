! Agent proposal gate (G): agent proposals are evaluated and
! verified in a fresh subprocess before they are stacked onto
! the current image.  Human listener definitions are not
! gated; they stay record + verify-after (J1/V1/V2).
!
! Why a subprocess, measured: a separate namespace in the
! same image cannot shadow an existing word for the laws
! that name it, and verify-factor-vocab reloads source
! files, wiping any in-image redefinition.  Appending a
! redefinition to a copy of the vocabulary file is a
! same-file redefinition error, and appending it as a second
! file duplicates the Lean definition.  So the subprocess
! (1) verifies the vocabulary as it stands (baseline),
! (2) loads the proposal (compile check), and (3) verifies
! a shadow file: the vocabulary's main source with the
! definitions the proposal replaces removed, plus the
! proposal text, through the bridge's own closure/merge
! helpers, so laws and cases see the proposed bodies.
!
! On acceptance the proposal is applied through agent-define
! (explicit "agent" provenance).  Either way the proposal
! and the gate verdict are recorded as a journal note entry
! (record-journal-note) when a journal is running; a
! rejection records the note with no definitions.
! See gate-docs.factor for the contract and its limits.
USING: accessors arrays ascii assocs calendar combinators
continuations factor.journal factor.journal.slice
factor.journal.trace
factor.lean factor.lean.decl factor.lean.private hashtables
io io.directories io.encodings.utf8 io.files io.files.info
io.launcher
io.pathnames json kernel make math math.order math.parser
namespaces
parser prettyprint sequences sets splitting strings system vocabs
vocabs.loader words ;
IN: factor.journal.gate

SYMBOL: gate-allow-regression?
SYMBOL: gate-timeout-seconds

<PRIVATE

CONSTANT: gate-marker "JOURNAL-GATE-JSON:"

: field ( assoc key -- value ) swap at ;

: error>string ( error -- string )
    unparse dup length 500 > [ 500 head "..." append ] when ;

: (ensure-lean-command) ( -- )
    lean-command get [
        home ".elan/bin/lean" append-path dup file-exists?
        [ lean-command set-global ] [ drop ] if
    ] unless ;

! Replaceable definition forms in shadow construction.
! Names are extracted from the proposal and the replaced
! definitions are cut from the vocabulary's main source by
! factor.journal.slice (limit 3): exact ranges from lexing,
! so several definitions on one line, ";" inside strings
! and comments between definitions all behave.  The line
! heuristic below remains only as a fallback for source the
! scanner cannot bound (raw-text forms such as STRING:).
! TUPLE:/GENERIC:/M: forms are not replaceable: a proposal
! redefining one surfaces as a translation or compile
! error rather than a clean verdict.
CONSTANT: replaceable-kinds
{ ":" "::" "V:" "V::" "MACRO:" "SYNTAX:" }

! Fallback definition-chunk scanner.  A chunk starts at a
! line whose trimmed form begins with ": ", ":: ", "V: " or
! "V:: " and ends at the first line ending in ";".
: def-start-name ( line -- name/f )
    [ blank? ] trim dup
    { ": " ":: " "V: " "V:: " }
    [ head? ] with any? [
        " " split harvest dup length 2 >=
        [ second ] [ drop f ] if
    ] [ drop f ] if ;

: proposal-names-heuristic ( text -- names )
    string-lines [ def-start-name ] map harvest members ;

: proposal-names ( text -- names )
    dup replaceable-kinds source-definition-names?
    [ nip ] [ proposal-names-heuristic ] if* ;

! Remove definition chunks named in names from text
! (fallback heuristic).
:: remove-defs-heuristic ( text names -- text' )
    V{ } clone :> kept
    f :> dropping!
    text string-lines [| line |
        line def-start-name :> name
        name [ name names member? dropping! ] when
        dropping [ ] [ line kept push ] if
        line [ blank? ] trim ";" tail? [ f dropping! ] when
    ] each
    kept "\n" join ;

:: remove-defs ( text names -- text' )
    text names replaceable-kinds
    remove-source-definitions?
    [ ] [ text names remove-defs-heuristic ] if* ;

: report-summary ( report -- assoc )
    [ "proved" over "proved" field { } or 2array ,
      "passed" over "passed" field { } or 2array ,
      "unproved" over "unproved" field { } or 2array ,
      "failed" over "failed" field { } or 2array ,
      "errors" over "errors" field { } or
        [ dup length 500 > [ 500 head "..." append ] when ]
        map 2array , drop ] { } make >hashtable ;

:: shadow-path ( vocab proposal-text -- path )
    vocab vocab-source-path :> main
    main [
        main utf8 file-contents
        proposal-text proposal-names remove-defs
        "\n" append proposal-text append :> shadow-text
        "/tmp/factor-journal-gate-shadow-"
        now timestamp>micros number>string append
        ".factor" append :> path
        shadow-text path utf8 set-file-contents
        path
    ] [ "no source file for declared vocabulary" throw ] if ;

:: proposal-verify ( vocab proposal-text -- summary )
    vocab (vocab-closure) :> names
    vocab proposal-text shadow-path :> shadow
    vocab vocab-source-path :> main
    names (closure-paths)
    [ dup main = [ drop shadow ] when ] map :> paths
    names (merge-types) :> types
    names "laws" (merge-named-decls) :> law-vocabs :> laws
    names "cases" (merge-named-decls) :> case-vocabs :> cases
    names (merge-preludes) :> prelude
    names (merge-excludes) :> excludes
    [ paths types excludes factor-files>lean/excluding
      :> translation
      vocab names but-last paths types prelude laws cases
      law-vocabs case-vocabs translation
      paths excludes (translation-scope) (vocab-report)
      report-summary ]
    [ error>string :> message
      [ "proved" { } 2array , "passed" { } 2array ,
        "unproved" laws [ "name" field ] map 2array ,
        "failed" cases [ "name" field ] map 2array ,
        "errors" message 1array 2array , ] { } make
      >hashtable ]
    recover
    shadow delete-file ;

:: lost-names ( baseline proposal key -- names )
    baseline proposal and [
        baseline key field { } or
        proposal key field { } or diff
    ] [ { } ] if ;

! Gate-failure trace route: when proved/passed names are
! lost under the proposal, replay cases here in the
! subprocess, where the proposal definitions are loaded,
! stepping into the proposal vocabulary.  Lost cases are
! traced first; a law-only failure traces the vocabulary's
! cases instead, since a case still passes differential
! testing when Factor and Lean change together, and the
! replay is what shows the new computation.  Lines only,
! so the report stays JSON-shaped; at most a few cases,
! each step-bounded.  Cases declared by dependency
! vocabularies are not in this vocabulary's record and
! are skipped.
CONSTANT: gate-trace-case-limit 3
CONSTANT: gate-trace-step-limit 200

:: (trace-one-case) ( vocab case -- lines )
    [ gate-trace-step-limit trace-step-limit
      [ case vocab 1array trace-case/vocabs trace>lines ]
      with-variable ]
    [ error>string 1array ] recover ;

:: (case-traces) ( vocab baseline proposal -- traces )
    baseline proposal "passed" lost-names :> lost-passed
    baseline proposal "proved" lost-names :> lost-proved
    vocab lean-declaration-record :> record
    record lost-passed lost-proved append empty? not and [
        record "cases" field { } or :> cases
        lost-passed empty?
        [ cases [ "name" field ] map ] [ lost-passed ] if
        dup length gate-trace-case-limit min head
        [| name |
            cases [| case |
                case "name" field name = ] find nip
        ] map [ ] filter
        [ dup "name" field
          swap vocab swap (trace-one-case) 2array ]
        map >hashtable
    ] [ H{ } clone ] if ;

:: gate-evaluate ( vocab proposal-path -- report )
    (ensure-lean-command)
    proposal-path utf8 file-contents :> proposal-text
    f :> exists?!
    [ vocab require t exists?! ] [ drop ] recover
    exists? [ vocab lean-declaration-record >boolean ]
    [ f ] if :> declared?
    f :> baseline!
    declared? [
        [ vocab verify-factor-vocab report-summary baseline! ]
        [ error>string :> message
          [ "proved" { } 2array , "passed" { } 2array ,
            "unproved" { } 2array , "failed" { } 2array ,
            "errors" message 1array 2array , ] { } make
          >hashtable baseline! ]
        recover
    ] when
    f :> compile-error!
    [ proposal-path run-file ]
    [ error>string compile-error! ] recover
    f :> proposal-report!
    declared? compile-error not and [
        [ vocab proposal-text proposal-verify proposal-report! ]
        [ error>string :> message
          [ "proved" { } 2array , "passed" { } 2array ,
            "unproved" { } 2array , "failed" { } 2array ,
            "errors" message 1array 2array , ] { } make
          >hashtable proposal-report! ]
        recover
    ] when
    f :> traces!
    baseline proposal-report and compile-error not and [
        [ vocab baseline proposal-report (case-traces)
          traces! ]
        [ drop ] recover
    ] when
    [ "mode" declared? [ "verified" ] [ "compile-only" ] if
        2array ,
      "declared" declared? 2array ,
      "vocab-exists" exists? 2array ,
      "compile-error" compile-error 2array ,
      "baseline" baseline 2array ,
      "proposal" proposal-report 2array ,
      "traces" traces H{ } clone or 2array , ] { } make
    >hashtable ;

: temp-base ( -- path )
    "/tmp/factor-journal-gate-"
    now timestamp>micros number>string append ;

:: run-gate-subprocess ( vocab proposal-path -- report/f stderr )
    temp-base :> base
    base ".factor" append :> script
    base ".out" append :> out-path
    base ".err" append :> err-path
    "USING: factor.journal.gate kernel ;\nIN: scratch\n"
    vocab unparse append " " append
    proposal-path unparse append
    " gate-subprocess-main\n" append
    script utf8 set-file-contents
    vocab-roots get [ "resource:" head? not ] filter
    dup empty? [ drop current-directory get 1array ] when
    ":" join :> roots
    [ <process>
      vm-path "-roots=" roots append script 3array >>command
      +closed+ >>stdin out-path >>stdout err-path >>stderr
      gate-timeout-seconds get 180 or seconds >>timeout
      run-process drop
      out-path utf8 file-contents :> output
      err-path utf8 file-contents :> errors
      output split-lines [ gate-marker head? ] find nip
      dup [ gate-marker length tail json> errors ]
      [ drop f errors ] if ]
    [ script out-path err-path 3array
      [ dup file-exists? [ delete-file ] [ drop ] if ] each ]
    finally ;

:: gate-verdict ( evaluation -- verdict reason lost-proved lost-passed )
    evaluation "compile-error" field :> compile-error
    evaluation "baseline" field :> baseline
    evaluation "proposal" field :> proposal
    baseline proposal "proved" lost-names :> lost-proved
    baseline proposal "passed" lost-names :> lost-passed
    baseline proposal and [
        proposal "errors" field { } or
        baseline "errors" field { } or diff
    ] [ { } ] if :> new-errors
    compile-error [
        "rejected" "compile error" lost-proved lost-passed
    ] [
        evaluation "declared" field not [
            "accepted"
            "compile-only: vocabulary has no declarations"
            lost-proved lost-passed
        ] [
            lost-proved empty? lost-passed empty? and
            new-errors empty? and [
                "accepted" "no regression"
                lost-proved lost-passed
            ] [
                gate-allow-regression? get [
                    "accepted"
                    "regression allowed by gate criteria"
                    lost-proved lost-passed
                ] [
                    "rejected"
                    new-errors empty?
                    [ "regression: proved/passed names lost" ]
                    [ "new verification errors" ] if
                    lost-proved lost-passed
                ] if
            ] if
        ] if
    ] if ;

PRIVATE>

! Subprocess entry point: evaluate the proposal in this
! fresh image and print one JSON report line for the parent.
: gate-subprocess-main ( vocab proposal-path -- )
    gate-evaluate >json gate-marker swap append print flush ;

! Gate criteria: by default a proposal must compile and,
! for a declared vocabulary, lose no proved/passed names
! and introduce no new verification errors.  Setting this
! allows regressions through (still recorded).
: set-gate-allow-regression ( ? -- )
    gate-allow-regression? set-global ;

! Propose definitions for vocab from source text.  The
! source is self-contained Factor (USING:/IN: plus
! definitions), as agent-define takes.  It is evaluated and
! verified in a subprocess first; on acceptance it is
! applied here through agent-define, on rejection nothing
! is applied.  The proposal and verdict are recorded as a
! journal note entry when a journal is running.  The report
! carries mode, verdict, applied, reason, lost names,
! baseline and proposal summaries, compile error, proposal
! hash and the journal note sequence (f if no journal).
:: agent-propose ( vocab source -- report )
    temp-base ".proposal" append :> proposal-path
    source proposal-path utf8 set-file-contents
    vocab proposal-path run-gate-subprocess
        :> stderr :> evaluation
    proposal-path delete-file
    evaluation [
        evaluation gate-verdict
            :> lost-passed :> lost-proved :> reason :> verdict
        f :> applied!
        f :> apply-error!
        verdict "accepted" = [
            [ source agent-define t applied! ]
            [ error>string apply-error! ] recover
        ] when
        [ "kind" "agent-proposal" 2array ,
          "vocab" vocab 2array ,
          "verdict" verdict 2array ,
          "mode" evaluation "mode" field 2array ,
          "applied" applied 2array ,
          "reason" reason 2array ,
          "proposal-hash" source journal-hash-string 2array ,
          "proposal" source 2array ,
          "lost-proved" lost-proved 2array ,
          "lost-passed" lost-passed 2array , ] { } make
        >hashtable "agent" record-journal-note :> journal-seq
        [ "vocab" vocab 2array ,
          "mode" evaluation "mode" field 2array ,
          "declared" evaluation "declared" field 2array ,
          "verdict" verdict 2array ,
          "applied" applied 2array ,
          "apply-error" apply-error 2array ,
          "reason" reason 2array ,
          "compile-error" evaluation "compile-error" field
            2array ,
          "baseline" evaluation "baseline" field 2array ,
          "proposal" evaluation "proposal" field 2array ,
          "lost-proved" lost-proved 2array ,
          "lost-passed" lost-passed 2array ,
          "traces" evaluation "traces" field
            H{ } clone or 2array ,
          "proposal-hash" source journal-hash-string 2array ,
          "journal-seq" journal-seq 2array ,
          "stderr" stderr 2array , ] { } make >hashtable
    ] [
        [ "vocab" vocab 2array ,
          "mode" f 2array ,
          "declared" f 2array ,
          "verdict" "rejected" 2array ,
          "applied" f 2array ,
          "apply-error" f 2array ,
          "reason" "gate subprocess produced no report" 2array ,
          "compile-error" f 2array ,
          "baseline" f 2array ,
          "proposal" f 2array ,
          "lost-proved" { } 2array ,
          "lost-passed" { } 2array ,
          "traces" H{ } clone 2array ,
          "proposal-hash" source journal-hash-string 2array ,
          "journal-seq" f 2array ,
          "stderr" stderr 2array , ] { } make >hashtable
    ] if ;

! Propose definitions for vocab from a file, wrapping
! agent-run-file's territory with the same gate.
: agent-propose-file ( vocab path -- report )
    utf8 file-contents agent-propose ;

! Print the single-step traces a rejected report carries:
! cases replayed word by word under the proposal
! definitions in the gate subprocess (factor.journal.trace).
:: gate-report-traces. ( report -- )
    report "traces" of dup [ >alist ] [ drop { } ] if
    [| pair |
        "case " pair first append ":" append print
        pair second [ "  " swap append print ] each
    ] each ;
