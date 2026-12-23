! Word status (SwiftForth WHERE/LOCATE analogue): one screen
! joining what the journal, the verification queue and crossref
! each know about a word -- current definition (source, effect,
! location), referrers in the loaded image, recent journal
! changes, the vocabulary's verification state, and the laws
! and cases that mention it.  Unknowns are stated, not
! smoothed over: no journal running, vocabulary never queued,
! and no declarations are each reported as such.
! See status-docs.factor for the contract and its limits.
USING: accessors arrays ascii assocs continuations definitions
effects factor.journal
factor.journal.replay factor.journal.slice factor.journal.verify
factor.lean.decl hashtables io io.encodings.utf8 io.files
io.files.info json
kernel math math.order namespaces prettyprint prettyprint.sections
sequences sequences.generalizations sorting splitting strings
tools.crossref vocabs words xml.data ;
IN: factor.journal.status

<PRIVATE

: word-vocab-name ( word -- name/f )
    vocabulary>> ;

: effect-string ( word -- string/f )
    dup word? [ stack-effect unparse ] [ drop f ] if ;

:: where-assoc ( word -- assoc/f )
    word where dup [
        first2 :> line :> path
        H{ } clone :> result
        path "path" result set-at
        line "line" result set-at
        result
    ] [ drop f ] if ;

! Source with the journal's route discipline: lean-source
! (exact), parser slice of the definition's file (exact
! range), else the prettyprinted body (lossy).
:: parser-slice ( word -- string/f )
    word where dup [
        first2 :> line :> path
        path file-exists? [
            path utf8 file-contents word name>> line
            source-definition-at? [ text>> ] [ f ] if*
        ] [ f ] if
    ] [ drop f ] if ;

: word-source ( word -- source route quality )
    dup "lean-source" word-prop dup [
        nip "lean-source" "exact"
    ] [
        drop dup parser-slice dup [
            nip "slice-parser" "slice-parser"
        ] [
            drop def>> unparse "prettyprint" "lossy"
        ] if
    ] if ;

:: referrer-entry ( def -- assoc )
    H{ } clone :> result
    def word? [
        def word-vocab-name "vocab" result set-at
        def name>> "name" result set-at
    ] [
        "other" "vocab" result set-at
        def unparse "name" result set-at
    ] if
    result ;

: referrers ( word -- entries )
    smart-usage [ referrer-entry ] map
    [ [ "vocab" of ] [ "name" of ] bi 2array ] sort-by ;

! Recent journal changes touching vocab+name in one journal
! file, newest last, at most five.  A missing or unreadable
! file is an explicit note, not an empty history.
:: journal-changes ( path vocab name -- assoc )
    path file-exists? [
        [ path read-journal ] [ drop f ] recover :> entries
        entries [
            entries [
                "definitions" of { } or [
                    dup "vocab" of vocab =
                    swap "name" of name = and
                ] any?
            ] filter :> hits
            hits 5 index-or-length tail* [| entry |
                entry "definitions" of
                [ dup "vocab" of vocab =
                  swap "name" of name = and ] filter first :> def
                H{ } clone :> change
                entry "seq" of "seq" change set-at
                entry "time" of "time" change set-at
                entry "provenance" of "provenance" change set-at
                def "forgotten" of "forgotten" change set-at
                def "effect" of "effect" change set-at
                change
            ] map :> changes
            H{ { "path" path } { "changes" changes } } clone
        ] [
            H{ { "path" path }
               { "note" "journal file unreadable" } } clone
        ] if
    ] [
        H{ { "path" path }
           { "note" "journal file does not exist" } } clone
    ] if ;

! Journal section: an explicitly given path wins; otherwise
! every active journal's file; otherwise say none is running.
:: journal-section ( vocab name path/f -- assoc )
    path/f [
        path/f vocab name journal-changes
        H{ { "running" f } } clone swap assoc-union
    ] [
        active-journals dup empty? [
            drop H{ { "running" f }
                    { "note" "no journal running" } } clone
        ] [
            [ path>> vocab name journal-changes ] map :> files
            H{ { "running" t } { "files" files } } clone
        ] if
    ] if ;

:: verification-section ( vocab -- assoc )
    verify-status [ "vocab" of vocab = ] find nip dup [
    ] [
        drop H{ { "vocab" vocab } { "state" "unknown" }
                { "note"
                  "vocabulary not known to the verify queue" } }
        clone
    ] if ;

! demo-double is demoDouble in Lean statements.
:: camel-name ( name -- camel )
    name "-" split1 :> rest :> head
    rest [ head rest capitalize append ] [ head ] if ;

:: mentions? ( text name -- ? )
    name text subseq? name camel-name text subseq? or ;

:: law-case-section ( vocab name -- assoc )
    vocab lean-declaration-record dup [
        dup "laws" of { } or
        [ "statement" of name mentions? ] filter
        [ "name" of ] map :> laws
        "cases" of { } or [
            dup "lean" of name mentions?
            swap "factor" of unparse name mentions? or
        ] filter [ "name" of ] map :> cases
        H{ { "laws" laws } { "cases" cases } } clone
    ] [
        drop H{ { "laws" { } } { "cases" { } }
                { "note" "no declarations for vocabulary" } }
        clone
    ] if ;

:: status-assoc ( word vocab name journal-path/f -- assoc )
    word [ word word-source ] [ f "none" "none" ] if
    :> quality :> route :> source
    H{ } clone :> result
    vocab "vocab" result set-at
    name "name" result set-at
    word >boolean "exists" result set-at
    word [ word effect-string ] [ f ] if
    "effect" result set-at
    word [ word where-assoc ] [ f ] if "where" result set-at
    source "source" result set-at
    route "source-route" result set-at
    quality "source-quality" result set-at
    word [ word referrers ] [ { } ] if
    "referrers" result set-at
    vocab name journal-path/f journal-section
    "journal" result set-at
    vocab verification-section "verification" result set-at
    vocab name law-case-section "laws-cases" result set-at
    result ;

:: find-word ( vocab name -- word/f )
    vocab lookup-vocab dup [
        words>> name swap at
    ] [ drop f ] if ;

: print-section ( title assoc -- )
    write ": " write unparse print ;

PRIVATE>

! Full status of a word object.  Journal history comes from
! the active journals, or is reported as not running.
:: word-status ( word -- assoc )
    word word word-vocab-name word name>> f status-assoc ;

! As word-status, with journal history read from path whether
! or not a journal is running on it.
:: word-status-from ( word path -- assoc )
    word word word-vocab-name word name>> path status-assoc ;

! Status by vocabulary and name; a missing word is reported
! with exists=f, journal and verification sections still
! filled from the names alone.
:: word-status/named ( vocab name -- assoc )
    vocab name find-word vocab name f status-assoc ;

:: word-status/named-from ( vocab name path -- assoc )
    vocab name find-word vocab name path status-assoc ;

: word-status. ( word -- )
    word-status
    dup "vocab" of write ":" write dup "name" of print
    "effect" over at unparse "effect" swap print-section
    "where" over at unparse "where" swap print-section
    "source" over at unparse "source" swap print-section
    "referrers" over at unparse "referrers" swap print-section
    "journal" over at unparse "journal" swap print-section
    "verification" over at unparse
    "verification" swap print-section
    "laws-cases" swap at unparse "laws-cases" swap
    print-section ;

:: word-status/named. ( vocab name -- )
    vocab name find-word dup [
        word-status.
    ] [
        drop vocab write ":" write name write
        " (not defined)" print
        vocab name f status-assoc
        "journal" over at unparse "journal" swap print-section
        "verification" swap at unparse
        "verification" swap print-section
    ] if ;
