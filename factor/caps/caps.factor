! Factor Music Words -- factor.caps: needs/fails
! annotations for words (prototype, 2026-12-31).
!
! Origin: a study of the Blood language suggested
! capability/failure annotations; ownership and
! linear types were rejected for Factor, but
! declaring what a word needs from the world and
! how it can fail fits beside the stack effect,
! which already declares what it does to the stack.
!
! Syntax choice: a declaration vocabulary in the
! style of factor.lean.decl, not a redefinition of
! : .  Redefining the defining words would fight
! every other defining form (::, GENERIC:, MACRO:,
! V:) and break reload; a declaration after the
! definition names the word explicitly, is
! idempotent under reload, and costs one line:
!
!   : read-config ( path -- config ) ... ;
!   CAPS: read-config needs file fails not-found parse-error ;
!
! Either section may be omitted, but at least one
! marker must appear.  A word in another vocabulary
! is named vocab:word.  Capability and failure
! names are checked against a known list (typos are
! load-time errors); extend it with register-cap /
! register-failure from code before the declaration.
!
! A vocabulary ceiling caps what its words may need,
! like a package-level permission limit:
!
!   VOCAB-CAPS: needs mutation ;
!
! Checking: a word's declared needs/fails must cover
! the union of the annotations of every annotated
! word reachable through its call graph (walking
! definition quotations, through unannotated words,
! so an unannotated intermediate cannot hide a
! capability).  Unannotated leaves contribute
! nothing: this is a declared-contract checker, not
! an effect inference, and its soundness is exactly
! the honesty of the leaf annotations.  Violations
! name the word, the missing names, and the callees
! that require them.  Ceiling violations are
! reported the same way.
USING: accessors arrays assocs combinators formatting io
hash-sets hashtables kernel lexer locals math namespaces parser
prettyprint quotations sequences sequences.generalizations sets
sorting splitting strings
vocabs vocabs.parser words ;
IN: factor.caps

SYMBOL: caps-annotations   ! word -> { needs fails } assoc
caps-annotations [ H{ } clone ] initialize
SYMBOL: caps-ceilings      ! vocab name -> needs array
caps-ceilings [ H{ } clone ] initialize
SYMBOL: known-needs
known-needs [ HS{ "file" "network" "randomness"
    "mutation" "clock" "environment" "process"
    "ffi" "io" } clone ] initialize
SYMBOL: known-fails
known-fails [ HS{ "division-by-zero" "not-found"
    "parse-error" "index-error" "type-error"
    "io-error" "invalid-argument" "overflow" }
    clone ] initialize

: register-cap ( name -- ) known-needs get adjoin ;
: register-failure ( name -- ) known-fails get adjoin ;

<PRIVATE

: (bad) ( detail -- * ) "CAPS: " prepend throw ;

:: (check-names) ( names known what -- names )
    names [ known in? not ] filter :> unknown
    unknown empty? [
        what " unknown: " unknown ", " join
        3append (bad)
    ] unless names ;

: (check-needs) ( names -- names )
    known-needs get "needs" (check-names) ;

: (check-fails) ( names -- names )
    known-fails get "fails" (check-names) ;

! Resolve "word" in the current vocabulary or
! "vocab:word" elsewhere, without creating words
! (lookup-word creates missing words, measured).
:: (find-in) ( vocab-name word-name -- word/f )
    vocab-name vocab-words
    [ name>> word-name = ] find nip ;

:: (resolve) ( token -- word )
    token ":" split1 :> ( prefix rest )
    rest [
        prefix rest (find-in)
    ] [
        current-vocab name>> token (find-in)
    ] if dup [ drop token "no such word: " prepend (bad) ]
    unless ;

! Tokens up to ";" split at needs/fails markers.
:: (scan-sections) ( -- needs fails )
    V{ } clone :> needs V{ } clone :> fails
    f :> section!
    [ scan-token dup ";" = not ] [
        :> token
        token "needs" = [ needs section! ] [
        token "fails" = [ fails section! ] [
        section [ token section push ]
        [ "name before needs/fails marker" (bad) ]
        if ] if ] if
    ] while drop
    needs >array fails >array ;

:: (declare-caps) ( -- )
    scan-token (resolve) :> word
    (scan-sections) :> ( needs fails )
    needs (check-needs) fails (check-fails)
    2array { "needs" "fails" } swap zip >hashtable
    word caps-annotations get set-at ;

:: (declare-ceiling) ( -- )
    (scan-sections) drop :> needs
    needs (check-needs)
    current-vocab name>> caps-ceilings get set-at ;

! Ceiling for another vocabulary, so one annotation
! vocabulary can cap the whole project in one place.
:: (declare-ceiling-for) ( -- )
    scan-token :> vocab-name
    (scan-sections) drop :> needs
    needs (check-needs)
    vocab-name caps-ceilings get set-at ;

! Words called from a definition, walking nested
! quotations (curry/map bodies included).
:: (walk) ( obj acc -- )
    obj word? [ obj acc adjoin ]
    [ obj quotation? [ obj [ acc (walk) ] each ]
      when ] if ;

:: (callees) ( word -- words )
    word def>> :> def
    def quotation? [
        HS{ } clone :> acc
        def acc (walk) acc members
    ] [ { } ] if ;

! Annotated words reachable from word, itself
! included, through any intermediates.
:: (reachable-annotated) ( word -- words )
    HS{ } clone :> seen V{ } clone :> found
    word 1array :> stack!
    [ stack empty? not ] [
        stack unclip-last :> w stack!
        w seen in? [
            w seen adjoin
            w caps-annotations get key?
            [ w found push ] when
            w (callees) stack append stack!
        ] unless
    ] while found >array ;

:: (union-of) ( words key -- names )
    words [ caps-annotations get at key of ] map
    concat members sort ;

PRIVATE>

SYNTAX: CAPS: (declare-caps) ;
SYNTAX: VOCAB-CAPS: (declare-ceiling) ;
SYNTAX: VOCAB-CAPS-FOR: (declare-ceiling-for) ;

! Programmatic annotation, same registry.
:: annotate-caps ( word needs fails -- )
    needs (check-needs) fails (check-fails)
    2array { "needs" "fails" } swap zip >hashtable
    word caps-annotations get set-at ;

: word-caps ( word -- assoc/f )
    caps-annotations get at ;

: clear-caps ( word -- )
    caps-annotations get delete-at ;

! What word actually requires: the union over every
! annotated word reachable from it, itself included.
:: inferred-caps ( word -- assoc )
    word (reachable-annotated) :> words
    words "needs" (union-of)
    words "fails" (union-of)
    2array { "needs" "fails" } swap zip >hashtable ;

<PRIVATE

:: (missing) ( word key -- names via )
    word (reachable-annotated) :> words
    word word-caps key of :> declared
    words key (union-of) declared diff members :> missing
    words [ caps-annotations get at key of
            missing intersect members empty? not ] filter
    [ name>> ] map sort
    missing sort swap ;

:: (violation) ( word kind needs fails via -- assoc )
    { "word" "kind" "missing-needs" "missing-fails"
      "via" }
    word name>> kind needs fails via 5 narray
    zip >hashtable ;

:: (under-declared) ( word -- assoc/f )
    word "needs" (missing) :> ( needs via-n )
    word "fails" (missing) :> ( fails via-f )
    needs empty? fails empty? and [ f ] [
        word "under-declared" needs fails
        via-n via-f union members sort (violation)
    ] if ;

:: (over-ceiling) ( word ceiling -- assoc/f )
    word inferred-caps "needs" of ceiling diff members :> over
    over empty? [ f ] [
        word "over-ceiling" over sort { } { }
        (violation)
    ] if ;

: (annotated-in) ( vocab-name -- words )
    vocab-words [ caps-annotations get key? ] filter ;

PRIVATE>

! All violations among annotated words of a
! vocabulary: under-declared contracts, plus
! ceiling breaches when VOCAB-CAPS: was declared.
:: caps-violations ( vocab-name -- violations )
    vocab-name (annotated-in) :> words
    words [ (under-declared) ] map sift
    vocab-name caps-ceilings get at :> ceiling
    ceiling [
        words [ ceiling (over-ceiling) ] map sift
        append
    ] when ;

! Coverage: annotated public words over public words
! (vocab-words lists public words only, measured).
:: caps-coverage ( vocab-name -- assoc )
    vocab-name vocab-words :> public
    public [ caps-annotations get key? ] count
    public length
    2array { "annotated" "public" } swap zip
    >hashtable ;

:: caps-report. ( vocab-name -- )
    vocab-name caps-violations :> violations
    violations empty? [
        vocab-name "caps: %s ok\n" printf
    ] [
        violations [ :> v
            "caps: " write v "word" of write bl
            v "kind" of write
            " missing-needs=" write
            v "missing-needs" of unparse write
            " missing-fails=" write
            v "missing-fails" of unparse write
            " via=" write v "via" of unparse print
        ] each
    ] if ;
