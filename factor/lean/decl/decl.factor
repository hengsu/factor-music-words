! Factor Music Words -- factor.lean.decl: in-file declarations for
! the Lean bridge (design §12.3, Route A2).
!
! A vocabulary that wants definition-time verification puts
! factor.lean.decl in its USING: line and writes LEAN-TYPES:,
! LAWS:, CASES: and LEAN-PRELUDE-FILE: declarations in its source
! file.  The parsing words below register the declarations, at
! load time, in a registry keyed by vocabulary name; the bridge
! (factor.lean) reads the registry in verify-factor-vocab.
! Factor's vocab tuple has no property slot (measured), so the
! registry lives here rather than on the vocab object itself.
!
! Declaration contents reuse the bridge's existing formats as data
! literals: LEAN-TYPES: takes the type-environment assoc (slot
! name to Lean type), LAWS: a sequence of spec assocs ("name",
! "statement", optional "tactic"), CASES: a sequence of case
! assocs ("name", "lean", "factor" quotation, optional "shape").
! CASES: quotations resolve word references at parse time, so
! LAWS:/CASES: declarations come after the definitions they
! mention.  LEAN-PRELUDE-FILE: names a Lean file (relative to
! the declaring source file) whose text is prepended to the
! generated Lean, for the type definitions the translation
! refers to (Note/Phrase for music, for example).
!
! Registering is idempotent under reload: types merge by slot
! name (later wins), laws and cases replace by "name", the
! prelude file replaces.  verify-factor-vocab additionally
! clears and reloads, so declarations removed from a file do
! not linger there.
USING: accessors arrays assocs continuations effects.parser
io io.pathnames kernel lexer locals locals.parser math math.parser
namespaces
parser quotations sequences sets splitting strings vectors
vocabs.parser words ;
IN: factor.lean.decl

! Registry: vocabulary name -> record assoc with keys "types"
! (assoc slot -> Lean type), "laws" and "cases" (sequences of
! spec/case assocs), "prelude-file" (string or f),
! "prelude-dir" (directory of the declaring file, or f) and
! "source-files" (declaration-bearing files, in order).
SYMBOL: lean-declarations
lean-declarations [ H{ } clone ] initialize

<PRIVATE

: (normalize-vocab-name) ( name -- name' )
    ".private" ?tail drop ;

: (current-lean-vocab) ( -- name )
    current-vocab name>> (normalize-vocab-name) ;

:: (new-record) ( -- record )
    H{ } clone :> record
    H{ } clone "types" record set-at
    V{ } clone "laws" record set-at
    V{ } clone "cases" record set-at
    V{ } clone "exclude" record set-at
    f "prelude-file" record set-at
    f "prelude-dir" record set-at
    V{ } clone "source-files" record set-at
    record ;

:: (record-for) ( name -- record )
    name (normalize-vocab-name) lean-declarations get
    [ drop (new-record) ] cache ;

:: (record-source) ( record -- record )
    location [ first ] [ f ] if* :> path
    path string? [
        path absolute-path :> apath
        apath record "source-files" of member?
        [ record ] [
            record dup "source-files" of apath suffix
            "source-files" rot set-at record
        ] if
    ] [ record ] if ;

:: (bad-declaration) ( form detail -- * )
    form " declaration: " detail 3append throw ;

:: (check-string) ( form value what -- value )
    value string? [ value ]
    [ form what " must be a string" append (bad-declaration) ] if ;

:: (check-types) ( form types -- types )
    types sequence? [
        form "expected a sequence of { slot type } pairs"
        (bad-declaration)
    ] unless
    types [ :> pair
        pair sequence? pair length 2 = and [
            form "each entry must be a { slot type } pair"
            (bad-declaration)
        ] unless
        form pair first "slot name" (check-string) drop
        form pair second "Lean type" (check-string) drop
    ] each
    types ;

:: (check-spec) ( form spec keys -- spec )
    spec assoc? [
        form "each entry must be an assoc" (bad-declaration)
    ] unless
    keys [ :> key
        form spec key of key (check-string) drop
    ] each
    spec ;

:: (check-laws) ( form laws -- laws )
    laws sequence? [
        form "expected a sequence of spec assocs" (bad-declaration)
    ] unless
    laws [ form swap { "name" "statement" } (check-spec) drop ] each
    laws [ "tactic" of ] filter
    [ form swap "tactic" of "tactic" (check-string) drop ] each
    laws ;

:: (check-cases) ( form cases -- cases )
    cases sequence? [
        form "expected a sequence of case assocs" (bad-declaration)
    ] unless
    cases [ :> case
        form case { "name" "lean" } (check-spec) drop
        case "factor" of quotation? [
            form "\"factor\" must be a quotation" (bad-declaration)
        ] unless
        case "shape" of [
            form case "shape" of "shape" (check-string) drop
        ] when
        case "laws" of [
            case "laws" of sequence? [
                form "\"laws\" must be a sequence of law names"
                (bad-declaration)
            ] unless
            case "laws" of
            [ form swap "law name" (check-string) drop ] each
        ] when
    ] each
    cases ;

! Append entries to a record sequence, replacing any entry with
! the same "name" (reload idempotence).
:: (merge-named) ( record key entries -- )
    record key of :> old
    entries [ "name" of ] map :> names
    old [ "name" of names member? not ] filter
    entries append >vector key record set-at ;

:: (declare-types) ( -- )
    scan-object ";" expect
    "LEAN-TYPES:" swap (check-types) :> types
    (current-lean-vocab) (record-for) (record-source) :> record
    record "types" of types assoc-union! drop ;

:: (declare-laws) ( -- )
    scan-object ";" expect
    "LAWS:" swap (check-laws) :> laws
    (current-lean-vocab) (record-for) (record-source) :> record
    record "laws" laws (merge-named) ;

:: (declare-cases) ( -- )
    scan-object ";" expect
    "CASES:" swap (check-cases) :> cases
    (current-lean-vocab) (record-for) (record-source) :> record
    record "cases" cases (merge-named) ;

! LEAN-EXCLUDE: names words the bridge must not translate,
! each with a reason.  Exclusion is explicit scope, never a
! silent skip: the report lists excluded words with reasons,
! and an exclusion naming no defined word is an error in the
! bridge (stale exclusions fail closed).
:: (check-exclude) ( form entries -- entries )
    entries sequence? [
        form "expected a sequence of { word reason } pairs"
        (bad-declaration)
    ] unless
    entries [ :> pair
        pair sequence? pair length 2 = and [
            form "each entry must be a { word reason } pair"
            (bad-declaration)
        ] unless
        form pair first "word name" (check-string) drop
        form pair second "reason" (check-string) drop
        pair second empty? [
            form "exclusion reason must not be empty"
            (bad-declaration)
        ] when
    ] each
    entries ;

:: (declare-exclude) ( -- )
    scan-object ";" expect
    "LEAN-EXCLUDE:" swap (check-exclude) :> entries
    (current-lean-vocab) (record-for) (record-source) :> record
    record "exclude" of entries append members >vector
    "exclude" record set-at ;

:: (declare-prelude-file) ( -- )
    scan-object ";" expect
    "LEAN-PRELUDE-FILE:" swap "prelude file" (check-string) :> path
    (current-lean-vocab) (record-for) (record-source) :> record
    path "prelude-file" record set-at
    location [ first ] [ f ] if* :> source
    source string?
    [ source absolute-path parent-directory "prelude-dir" record set-at ]
    when ;

PRIVATE>

! The registered declarations for a vocabulary, or f when the
! vocabulary has none.  The record is the live registry entry;
! callers must not mutate it.
: lean-declaration-record ( vocab-name -- record/f )
    (normalize-vocab-name) lean-declarations get at ;

! Forget a vocabulary's declarations.  verify-factor-vocab
! clears before reloading the source files, so the registry
! always reflects the files as they are now.
: clear-lean-declarations ( vocab-name -- )
    (normalize-vocab-name) lean-declarations get delete-at ;

<PRIVATE

:: (coverage-entries) ( vocab-names key -- entries )
    vocab-names [ lean-declaration-record ] map
    [ ] filter [ key of ] map concat ;

: (entry-names) ( entries -- names )
    [ "name" of ] map ;

:: (case-law-pairs) ( cases -- pairs )
    cases [ :> case
        case "laws" of f or
        [ case "name" of 2array ] map
    ] map concat ;

:: (cases-for-law) ( pairs law -- case-names )
    pairs [ first law = ] filter [ second ] map ;

PRIVATE>

! Differential conformance coverage: which declared cases
! instantiate which declared laws.  A case names the laws it
! covers under its "laws" key; untagged cases still run as
! general conformance checks but cover no law explicitly.
! Unknown law names in tags are reported, never ignored.
:: law-case-coverage ( vocab-names -- report )
    vocab-names "laws" (coverage-entries) (entry-names) :> laws
    vocab-names "cases" (coverage-entries) :> cases
    cases (case-law-pairs) :> pairs
    laws [ dup pairs swap (cases-for-law) 2array ] map :> mapping
    mapping [ second empty? ] filter [ first ] map >array :> uncovered
    pairs [ first ] map laws diff >array :> unknown
    H{ } clone :> report
    laws length "total" report set-at
    laws length uncovered length - "covered" report set-at
    uncovered "uncovered" report set-at
    unknown "unknown" report set-at
    mapping "mapping" report set-at
    cases length "cases" report set-at
    report ;

:: law-case-coverage. ( vocab-names -- )
    vocab-names law-case-coverage :> report
    report "mapping" of [ first2
        dup empty? [ drop " UNCOVERED" ]
        [ " " join " " prepend ] if
        append print
    ] each
    "covered " report "covered" of number>string append
    "/" append report "total" of number>string append
    ", cases " append report "cases" of number>string append
    print ;

SYNTAX: LEAN-TYPES: (declare-types) ;
SYNTAX: LAWS: (declare-laws) ;
SYNTAX: CASES: (declare-cases) ;
SYNTAX: LEAN-PRELUDE-FILE: (declare-prelude-file) ;
SYNTAX: LEAN-EXCLUDE: (declare-exclude) ;

! ---------- Route B: V: / V:: defining words (design §12.4) ----------
! V: has the syntax of : and V:: the syntax of ::; each
! defines the word the same way (effects.parser (:) /
! locals.parser (::), then define-declared, mirroring
! Factor's own : and ::), and additionally captures the
! exact source text from the lexer into the word property
! "lean-source" (normalised to start with : or ::), the
! definition-time search vocabularies into "lean-vocabs",
! and resets the attached laws/cases ("lean-laws" /
! "lean-cases") on redefinition.
! LAW: / CASE: after a V: or V:: definition attach one
! spec/case assoc (the existing formats) to that word,
! replacing by "name" on repetition.
!
! Auto-verify on definition is opt-in: set lean-auto-verify
! true and it runs the hook factor.lean installs
! (lean-verify-hook, a quotation ( word -- report )) after
! each V: / V:: definition, storing the report in the word
! property "lean-report".  Default off: a Lean invocation
! takes seconds and laws are usually written after the
! definition, so definition-time verification would mostly
! check L0 alone.

SYMBOL: lean-auto-verify
lean-auto-verify [ f ] initialize

SYMBOL: lean-verify-hook
lean-verify-hook [ f ] initialize

<PRIVATE

:: (extract-source) ( start-line start-col -- text )
    lexer get :> lx
    lx text>> :> lines
    lx line>> 1 - :> end-line
    lx column>> :> end-col
    start-line end-line = [
        start-col end-col start-line lines nth subseq
    ] [
        start-col start-line lines nth length
        start-line lines nth subseq
        start-line 1 + end-line lines subseq
        0 end-col end-line lines nth subseq
        3array "\n" join
    ] if ;

:: (search-vocab-names) ( -- names )
    manifest get search-vocabs>>
    [ dup string? [ ] [ name>> ] if ] map ;

! parse is (:) or (::), both ( -- word def effect );
! prefix is the defining token as written ("V:" / "V::")
! and normalised its plain form (":" / "::").
:: (define-verified) ( parse prefix normalised -- )
    lexer get parsing-words>> last :> pw
    pw line>> 1 - :> start-line
    pw column>> prefix length - :> start-col
    parse call( -- word def effect ) :> effect :> def :> word
    word def effect define-declared
    start-line start-col (extract-source) :> raw
    raw prefix head?
    [ normalised raw prefix length tail append ] [ raw ] if
    :> source
    word source "lean-source" set-word-prop
    word (search-vocab-names) "lean-vocabs" set-word-prop
    word V{ } clone "lean-laws" set-word-prop
    word V{ } clone "lean-cases" set-word-prop
    lean-auto-verify get lean-verify-hook get and [
        [ word lean-verify-hook get call( word -- report )
          :> report
          word report "lean-report" set-word-prop ]
        [ :> error
          word error "lean-report" set-word-prop ]
        recover
    ] when ;

:: (attach-declaration) ( form key entry -- )
    last-word :> word
    word "lean-source" word-prop [
        word key word-prop :> old
        old [ "name" of entry "name" of = not ] filter
        entry suffix >vector :> entries
        word entries key set-word-prop
    ] [
        form " declaration: previous word was not defined with V: or V::"
        append throw
    ] if ;

:: (declare-law) ( -- )
    scan-object ";" expect
    "LAW:" swap 1array (check-laws) first :> entry
    "LAW:" "lean-laws" entry (attach-declaration) ;

:: (declare-case) ( -- )
    scan-object ";" expect
    "CASE:" swap 1array (check-cases) first :> entry
    "CASE:" "lean-cases" entry (attach-declaration) ;

PRIVATE>

SYNTAX: V: [ (:) ] "V:" ":" (define-verified) ;
SYNTAX: V:: [ (::) ] "V::" "::" (define-verified) ;
SYNTAX: LAW: (declare-law) ;
SYNTAX: CASE: (declare-case) ;
